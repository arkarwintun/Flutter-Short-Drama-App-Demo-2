import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/logging/evidence_log.dart';
import '../../../catalog/domain/entities/series_catalog.dart';
import '../../../catalog/presentation/providers/catalog_providers.dart';
import '../../../entitlement/domain/entities/entitlement_state.dart';
import '../../../entitlement/presentation/providers/entitlement_providers.dart';
import '../../data/playback_session.dart';
import '../../domain/entities/playback_telemetry.dart';
import '../../domain/entities/player_view_state.dart';

final playerControllerProvider = AsyncNotifierProvider.autoDispose
    .family<PlayerController, PlayerViewState, String>(PlayerController.new);

class PlayerController
    extends AutoDisposeFamilyAsyncNotifier<PlayerViewState, String> {
  PlaybackSession? _session;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _hadNetwork = true;
  Future<void> _seekQueue = Future<void>.value();

  @override
  Future<PlayerViewState> build(String initialEpisodeId) async {
    ref.onDispose(() {
      unawaited(_retireActive(reason: 'provider_disposed'));
      unawaited(_connectivitySub?.cancel());
    });

    // Don't watch entitlements here — purchase would rebuild and open a 2nd session.
    final series = await ref.watch(seriesCatalogProvider.future);
    final entitlements =
        ref.read(entitlementControllerProvider).valueOrNull ??
            const EntitlementState();

    _connectivitySub ??=
        Connectivity().onConnectivityChanged.listen(_onConnectivityChanged);

    final selected = series.byId(initialEpisodeId) ?? series.playlist.first;
    final view = _viewFor(
      series: series,
      selected: selected,
      entitlements: entitlements,
    );

    if (!view.isLocked) {
      Future.microtask(() => _startSession(selected));
    } else {
      unawaited(
        EvidenceLog.mark(
          'LOCKED_GATE episode=${selected.id} media_request_skipped=true '
          'url=${selected.mediaUrl}',
          tag: 'PlaybackSession',
        ),
      );
    }

    return view;
  }

  VideoPlayerController? get activeController => _session?.controller;

  Future<void> selectEpisode(String episodeId) async {
    final current = state.valueOrNull;
    if (current == null) return;

    final entitlements =
        ref.read(entitlementControllerProvider).valueOrNull ??
            const EntitlementState();
    final next = current.series.byId(episodeId);
    if (next == null) return;

    if (current.selected.id == episodeId &&
        ((current.isLocked && next.isFree == false) ||
            (_session != null &&
                !_session!.isRetired &&
                _session!.episode.id == episodeId))) {
      if (current.isLocked) {
        state = AsyncData(current.copyWith(showUnlockPrompt: true));
      }
      return;
    }

    await _retireActive(reason: 'selection_changed:$episodeId');

    final view = _viewFor(
      series: current.series,
      selected: next,
      entitlements: entitlements,
    );
    state = AsyncData(view);

    if (view.isLocked) {
      unawaited(
        EvidenceLog.mark(
          'LOCKED_GATE episode=${next.id} media_request_skipped=true '
          'url=${next.mediaUrl}',
          tag: 'PlaybackSession',
        ),
      );
      return;
    }

    await _startSession(next);
  }

  Future<void> retry() async {
    final session = _session;
    if (session == null || session.isRetired) {
      final current = state.valueOrNull;
      if (current == null || current.isLocked) return;
      await _startSession(current.selected);
      return;
    }
    await session.manualRetry();
  }

  Future<void> togglePlayPause() async {
    final controller = _session?.controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }
  }

  Future<void> seekRelative(Duration delta) {
    _seekQueue = _seekQueue
        .catchError((Object _) {})
        .then((_) => _seekRelativeNow(delta));
    return _seekQueue;
  }

  Future<void> _seekRelativeNow(Duration delta) async {
    final session = _session;
    final controller = session?.controller;
    if (session == null || controller == null || !controller.value.isInitialized) {
      return;
    }
    final next = controller.value.position + delta;
    final clamped = next < Duration.zero
        ? Duration.zero
        : (next > controller.value.duration
            ? controller.value.duration
            : next);
    await controller.seekTo(clamped);
    unawaited(
      EvidenceLog.mark(
        'SEEK_USER session=${session.sessionId} to=$clamped',
        tag: 'PlaybackSession',
      ),
    );
  }

  Future<void> dismissUnlockPrompt() async {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(showUnlockPrompt: false));
  }

  Future<void> purchaseEpisodeAndPlay(String episodeId) async {
    await ref
        .read(entitlementControllerProvider.notifier)
        .purchaseEpisode(episodeId);

    final current = state.valueOrNull;
    if (current == null) return;

    final episode = current.series.byId(episodeId);
    if (episode == null) return;

    final entitlements =
        ref.read(entitlementControllerProvider).valueOrNull ??
            const EntitlementState();

    await _retireActive(reason: 'post_purchase:$episodeId');
    final view = _viewFor(
      series: current.series,
      selected: episode,
      entitlements: entitlements,
    );
    state = AsyncData(view);
    await _startSession(episode);
  }

  PlayerViewState _viewFor({
    required SeriesCatalog series,
    required Episode selected,
    required EntitlementState entitlements,
  }) {
    final unlocked = entitlements.hasAccess(
      episodeId: selected.id,
      isFree: selected.isFree,
    );

    if (!unlocked) {
      return PlayerViewState(
        series: series,
        selected: selected,
        isLocked: true,
        showUnlockPrompt: true,
        controllerInitialized: false,
        telemetry: PlaybackTelemetry.empty(
          sessionId: 'locked',
          episodeId: selected.id,
          maxAutoRetries: AppConstants.maxAutoRetries,
        ).copyWith(phase: PlaybackPhase.locked),
      );
    }

    return PlayerViewState(
      series: series,
      selected: selected,
      isLocked: false,
      showUnlockPrompt: false,
      controllerInitialized: false,
      telemetry: PlaybackTelemetry.empty(
        sessionId: 'pending',
        episodeId: selected.id,
        maxAutoRetries: AppConstants.maxAutoRetries,
      ).copyWith(phase: PlaybackPhase.preparing),
    );
  }

  Future<void> _startSession(Episode episode) async {
    await _retireActive(reason: 'before_start:${episode.id}');
    final session = PlaybackSession(
      episode: episode,
      onTelemetry: _onTelemetry,
      onCompleted: _onCompleted,
      onFatal: (error) {
        unawaited(
          EvidenceLog.mark(
            'FATAL episode=${episode.id} error=$error',
            tag: 'PlaybackSession',
          ),
        );
      },
    );
    _session = session;
    await session.start();
  }

  void _onTelemetry(PlaybackTelemetry telemetry) {
    final current = state.valueOrNull;
    if (current == null) return;
    if (_session == null || _session!.isRetired) return;
    if (telemetry.sessionId != _session!.sessionId) {
      unawaited(
        EvidenceLog.mark(
          'IGNORED_STALE_TELEMETRY session=${telemetry.sessionId} '
          'active=${_session!.sessionId}',
          tag: 'PlaybackSession',
        ),
      );
      return;
    }
    if (telemetry.episodeId != current.selected.id) return;

    state = AsyncData(
      current.copyWith(
        telemetry: telemetry,
        controllerInitialized:
            _session?.controller?.value.isInitialized ?? false,
        showUnlockPrompt: false,
        isLocked: false,
      ),
    );
  }

  Future<void> _onCompleted(String episodeId) async {
    final session = _session;
    if (session == null ||
        session.isRetired ||
        session.episode.id != episodeId) {
      unawaited(
        EvidenceLog.mark(
          'IGNORED_STALE_COMPLETION episode=$episodeId '
          'active=${session?.episode.id}',
          tag: 'PlaybackSession',
        ),
      );
      return;
    }

    final current = state.valueOrNull;
    if (current == null) return;
    if (episodeId != current.selected.id) return;

    final next = current.series.nextAfter(episodeId);
    if (next == null) {
      unawaited(
        EvidenceLog.mark(
          'PLAYLIST_END after=$episodeId',
          tag: 'PlaybackSession',
        ),
      );
      return;
    }

    final entitlements =
        ref.read(entitlementControllerProvider).valueOrNull ??
            const EntitlementState();
    final unlocked = entitlements.hasAccess(
      episodeId: next.id,
      isFree: next.isFree,
    );

    unawaited(
      EvidenceLog.mark(
        'AUTOPLAY_NEXT from=$episodeId to=${next.id} unlocked=$unlocked',
        tag: 'PlaybackSession',
      ),
    );

    await _retireActive(reason: 'autoplay_advance:$episodeId->${next.id}');
    final view = _viewFor(
      series: current.series,
      selected: next,
      entitlements: entitlements,
    );
    state = AsyncData(view);

    if (!unlocked) {
      unawaited(
        EvidenceLog.mark(
          'LOCKED_GATE episode=${next.id} media_request_skipped=true '
          'url=${next.mediaUrl}',
          tag: 'PlaybackSession',
        ),
      );
      return;
    }

    await _startSession(next);
  }

  Future<void> _onConnectivityChanged(List<ConnectivityResult> results) async {
    final online = results.any((item) => item != ConnectivityResult.none);
    AppLogger.network('Connectivity changed online=$online results=$results');

    if (!_hadNetwork && online) {
      unawaited(
        EvidenceLog.mark(
          'NETWORK_RESTORED online=$online',
          tag: 'Network',
        ),
      );
      final session = _session;
      if (session != null && !session.isRetired) {
        final phase = state.valueOrNull?.telemetry.phase;
        if (phase == PlaybackPhase.waitingForNetwork ||
            phase == PlaybackPhase.needsManualRetry ||
            phase == PlaybackPhase.buffering ||
            phase == PlaybackPhase.error) {
          unawaited(
            EvidenceLog.mark(
              'Network restored — attempting automatic recovery',
              tag: 'Network',
            ),
          );
          await session.recoverAfterNetworkRestored();
        }
      }
    }

    if (!online) {
      unawaited(
        EvidenceLog.mark('NETWORK_LOST results=$results', tag: 'Network'),
      );
      final current = state.valueOrNull;
      if (current != null && !current.isLocked) {
        state = AsyncData(
          current.copyWith(
            telemetry: current.telemetry.copyWith(
              phase: PlaybackPhase.waitingForNetwork,
              lastError: 'Network unavailable. Waiting to recover…',
            ),
          ),
        );
      }
    }

    _hadNetwork = online;
  }

  Future<void> _retireActive({required String reason}) async {
    final session = _session;
    _session = null;
    if (session != null) {
      await session.retire(reason: reason);
    }
  }
}
