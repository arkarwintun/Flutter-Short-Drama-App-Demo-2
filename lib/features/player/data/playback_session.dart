import 'dart:async';
import 'dart:ui' show Size;

import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/logging/evidence_log.dart';
import '../../catalog/domain/entities/series_catalog.dart';
import '../domain/entities/playback_telemetry.dart';

typedef TelemetryListener = void Function(PlaybackTelemetry telemetry);
typedef CompletedListener = void Function(String episodeId);
typedef FatalListener = void Function(Object error);

/// One [VideoPlayerController] for a single episode open.
/// Call [retire] when switching away or leaving the player.
class PlaybackSession {
  PlaybackSession({
    required this.episode,
    required this.onTelemetry,
    required this.onCompleted,
    required this.onFatal,
    this.resumeAt,
  }) : sessionId = const Uuid().v4();

  final Episode episode;
  final Duration? resumeAt;
  final TelemetryListener onTelemetry;
  final CompletedListener onCompleted;
  final FatalListener onFatal;
  final String sessionId;

  VideoPlayerController? _controller;
  bool _retired = false;
  bool _completedEmitted = false;
  bool _firstFrameLogged = false;
  bool _thirtySecondLogged = false;
  bool _recoveryInFlight = false;
  bool _openInProgress = false;
  bool _awaitingManualRetry = false;
  bool _logResumeOnNextFrame = false;
  int _autoRetryCount = 0;
  int _stallCount = 0;
  Duration _totalStall = Duration.zero;
  DateTime? _playbackStartedAt;
  DateTime? _firstFrameAt;
  DateTime? _stallStartedAt;
  DateTime? _networkRestoreAt;
  Timer? _stallTimer;
  Timer? _retryTimer;
  String? _lastError;
  String? _bandwidthHint;
  Duration _lastKnownPosition = Duration.zero;
  Size? _lastLoggedSize;
  DateTime? _lastTrackPoll;
  String? _lastTrackKey;
  bool _trackPollInFlight = false;

  VideoPlayerController? get controller => _controller;
  bool get isRetired => _retired;
  int get autoRetryCount => _autoRetryCount;

  Future<void> start() async {
    if (_retired) return;
    _playbackStartedAt = DateTime.now();
    unawaited(
      EvidenceLog.mark(
        'START session=$sessionId episode=${episode.id} url=${episode.mediaUrl}',
        tag: 'PlaybackSession',
      ),
    );
    if (episode.isNetworkTestTarget && episode.renditions.isNotEmpty) {
      final ladder = episode.renditions
          .map((r) => '${r.name}:${r.bandwidthBps}bps')
          .join(', ');
      unawaited(
        EvidenceLog.mark(
          'HLS_LADDER episode=${episode.id} renditions=[$ladder]',
          tag: 'PlaybackSession',
        ),
      );
    }
    await _openController(resumeAt: resumeAt);
  }

  Future<void> manualRetry() async {
    if (_retired || _openInProgress) return;
    _retryTimer?.cancel();
    _recoveryInFlight = false;
    _awaitingManualRetry = false;
    _logResumeOnNextFrame = false;
    final position = _resumePosition();
    unawaited(
      EvidenceLog.mark(
        'MANUAL_RETRY session=$sessionId episode=${episode.id} at=$position',
        tag: 'PlaybackSession',
      ),
    );
    _networkRestoreAt = DateTime.now();
    _autoRetryCount = 0;
    _lastError = null;
    await _reopen(resumeAt: position, reason: 'manual_retry');
  }

  Future<void> recoverAfterNetworkRestored() async {
    if (_retired || _recoveryInFlight || _awaitingManualRetry) return;
    if (_autoRetryCount >= AppConstants.maxAutoRetries) {
      _enterManualRetry();
      return;
    }
    _beginAutoRetry();
  }

  /// ExoPlayer reports position 0 after a network error. Keep the last
  /// position seen while the frame was still valid.
  Duration _resumePosition() {
    final live = _controller?.value.position ?? Duration.zero;
    if (live > Duration.zero) return live;
    if (_lastKnownPosition > Duration.zero) return _lastKnownPosition;
    return resumeAt ?? Duration.zero;
  }

  void _beginAutoRetry() {
    if (_retired || _recoveryInFlight || _awaitingManualRetry) return;
    _recoveryInFlight = true;
    final position = _resumePosition();
    _autoRetryCount += 1;
    _networkRestoreAt ??= DateTime.now();
    unawaited(
      EvidenceLog.mark(
        'AUTO_RETRY session=$sessionId attempt=$_autoRetryCount at=$position',
        tag: 'PlaybackSession',
      ),
    );
    _emit(phase: PlaybackPhase.retrying);
    _retryTimer?.cancel();
    _retryTimer = Timer(AppConstants.retryBackoff, () {
      if (_retired) return;
      unawaited(_reopen(resumeAt: position, reason: 'auto_retry'));
    });
  }

  void _enterManualRetry() {
    if (_awaitingManualRetry) return;
    _awaitingManualRetry = true;
    _recoveryInFlight = false;
    _retryTimer?.cancel();
    AppLogger.session(
      'AUTO_RETRY_EXHAUSTED session=$sessionId episode=${episode.id}',
    );
    _emit(
      phase: PlaybackPhase.needsManualRetry,
      lastError: 'Automatic recovery attempts exhausted. Tap Retry.',
    );
  }

  Future<void> retire({required String reason}) async {
    if (_retired) return;
    _retired = true;
    _stallTimer?.cancel();
    _retryTimer?.cancel();
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      controller.removeListener(_handleControllerTick);
      try {
        await controller.pause();
      } catch (_) {}
      await controller.dispose();
    }
    unawaited(
      EvidenceLog.mark(
        'RETIRED session=$sessionId episode=${episode.id} reason=$reason '
        'media_requests_stopped=true',
        tag: 'PlaybackSession',
      ),
    );
  }

  Future<void> _openController({Duration? resumeAt}) async {
    if (_retired) return;
    _emit(phase: PlaybackPhase.preparing, clearError: true);

    final next = VideoPlayerController.networkUrl(
      Uri.parse(episode.mediaUrl),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
      httpHeaders: const {
        'User-Agent': 'ShortDramaApp/1.0 (Flutter video_player)',
      },
    );

    try {
      await next.initialize();
      if (_retired) {
        await next.dispose();
        return;
      }

      final previous = _controller;
      _controller = next;
      next.addListener(_handleControllerTick);

      if (previous != null) {
        previous.removeListener(_handleControllerTick);
        await previous.dispose();
        AppLogger.session(
          'PREVIOUS_CONTROLLER_DISPOSED session=$sessionId episode=${episode.id}',
        );
      }

      if (resumeAt != null && resumeAt > Duration.zero) {
        final safe =
            resumeAt > next.value.duration && next.value.duration > Duration.zero
                ? next.value.duration
                : resumeAt;
        await next.seekTo(safe);
        AppLogger.session('SEEK_RESUME session=$sessionId to=$safe');
      }

      if (_networkRestoreAt != null) {
        _logResumeOnNextFrame = true;
      }
      await next.play();
      _bandwidthHint = episode.isNetworkTestTarget
          ? 'HLS ABR active (${episode.renditions.map((r) => '${r.name}@${r.bandwidthBps}bps').join(', ')})'
          : 'Progressive ${episode.mediaType.name.toUpperCase()}';
      _recoveryInFlight = false;
      _emit(phase: PlaybackPhase.playing, resumedFrom: resumeAt);
    } catch (error) {
      if (identical(_controller, next)) {
        _controller = null;
      }
      next.removeListener(_handleControllerTick);
      try {
        await next.dispose();
      } catch (_) {}
      if (_retired) return;
      _lastError = error.toString();
      AppLogger.session(
        'OPEN_FAILED session=$sessionId episode=${episode.id} error=$error',
      );
      _recoveryInFlight = false;
      await _handlePlaybackFailure(error);
    }
  }

  Future<void> _reopen({
    required Duration resumeAt,
    required String reason,
  }) async {
    if (_retired) return;
    _openInProgress = true;
    _recoveryInFlight = true;
    _logResumeOnNextFrame = false;
    try {
      final existing = _controller;
      _controller = null;
      if (existing != null) {
        existing.removeListener(_handleControllerTick);
        try {
          await existing.dispose();
        } catch (_) {}
      }
      AppLogger.session(
        'REOPEN session=$sessionId reason=$reason resumeAt=$resumeAt',
      );
      await _openController(resumeAt: resumeAt);
    } finally {
      _openInProgress = false;
    }
  }

  void _pollSelectedTrack(VideoPlayerController controller) {
    if (!controller.isVideoTrackSupportAvailable()) return;
    final now = DateTime.now();
    if (_trackPollInFlight) return;
    if (_lastTrackPoll != null &&
        now.difference(_lastTrackPoll!) < const Duration(seconds: 2)) {
      return;
    }
    _lastTrackPoll = now;
    _trackPollInFlight = true;
    unawaited(() async {
      try {
        final tracks = await controller.getVideoTracks();
        if (_retired) return;
        final selected = tracks.where((track) => track.isSelected);
        if (selected.isEmpty) return;
        final track = selected.first;
        final key =
            '${track.width}x${track.height}@${track.bitrate}@${track.label}';
        if (key == _lastTrackKey) return;
        _lastTrackKey = key;
        await EvidenceLog.mark(
          'TRACK session=$sessionId episode=${episode.id} '
          'selected=${track.width ?? 0}x${track.height ?? 0} '
          'bitrate=${track.bitrate ?? 0} label=${track.label ?? '-'} '
          'position=${controller.value.position}',
          tag: 'PlaybackSession',
        );
      } catch (_) {
        // Older platform builds do not expose track selection.
      } finally {
        _trackPollInFlight = false;
      }
    }());
  }

  void _handleControllerTick() {
    if (_retired) return;
    final controller = _controller;
    if (controller == null) return;

    final value = controller.value;
    if (!value.hasError &&
        value.isInitialized &&
        value.position > Duration.zero) {
      _lastKnownPosition = value.position;
    }
    if (value.hasError) {
      if (!_recoveryInFlight && !_awaitingManualRetry) {
        unawaited(
          _handlePlaybackFailure(
            value.errorDescription ?? 'Unknown player error',
          ),
        );
      }
      return;
    }

    final visibleFrame = value.isInitialized &&
        value.size != Size.zero &&
        (value.isPlaying || value.position > Duration.zero);

    if (value.isInitialized) {
      _pollSelectedTrack(controller);
    }

    if (value.isInitialized &&
        value.size != Size.zero &&
        value.size != _lastLoggedSize) {
      _lastLoggedSize = value.size;
      unawaited(
        EvidenceLog.mark(
          'RENDITION session=$sessionId episode=${episode.id} '
          'size=${value.size.width.toInt()}x${value.size.height.toInt()} '
          'position=${value.position}',
          tag: 'PlaybackSession',
        ),
      );
    }

    if (!_firstFrameLogged && visibleFrame) {
      _firstFrameLogged = true;
      _firstFrameAt = DateTime.now();
      final ttff = _playbackStartedAt == null
          ? null
          : _firstFrameAt!.difference(_playbackStartedAt!);
      unawaited(
        EvidenceLog.mark(
          'FIRST_FRAME session=$sessionId episode=${episode.id} ttff=$ttff',
          tag: 'PlaybackSession',
        ),
      );
    }

    if (_logResumeOnNextFrame &&
        value.isInitialized &&
        value.size != Size.zero &&
        value.isPlaying) {
      final restoredAt = _networkRestoreAt;
      _logResumeOnNextFrame = false;
      _networkRestoreAt = null;
      if (restoredAt != null) {
        final resumeLatency = DateTime.now().difference(restoredAt);
        unawaited(
          EvidenceLog.mark(
            'RESUME_FRAME session=$sessionId resumeLatency=$resumeLatency '
            'position=${value.position}',
            tag: 'PlaybackSession',
          ),
        );
      }
    }

    if (!_thirtySecondLogged &&
        _firstFrameLogged &&
        value.position >= const Duration(seconds: 30)) {
      _thirtySecondLogged = true;
      final fromFirstFrame = _firstFrameAt == null
          ? null
          : DateTime.now().difference(_firstFrameAt!);
      unawaited(
        EvidenceLog.mark(
          'PLAYHEAD_30S session=$sessionId position=${value.position} '
          'stallCount=$_stallCount totalStall=$_totalStall '
          'elapsedFromFirstFrame=$fromFirstFrame',
          tag: 'PlaybackSession',
        ),
      );
    }

    if (value.isBuffering && value.isPlaying) {
      _stallStartedAt ??= DateTime.now();
      _stallTimer ??= Timer(AppConstants.stallGracePeriod, () {
        if (_retired || _controller == null) return;
        if (_controller!.value.isBuffering) {
          _stallCount += 1;
          unawaited(
            EvidenceLog.mark(
              'STALL_DETECTED session=$sessionId count=$_stallCount '
              'position=${_controller!.value.position}',
              tag: 'PlaybackSession',
            ),
          );
          _emit(phase: PlaybackPhase.buffering);
        }
      });
    } else if (_stallStartedAt != null) {
      final stalledFor = DateTime.now().difference(_stallStartedAt!);
      if (stalledFor >= AppConstants.stallGracePeriod) {
        _totalStall += stalledFor;
      }
      _stallStartedAt = null;
      _stallTimer?.cancel();
      _stallTimer = null;
    }

    final nearEnd = value.duration > Duration.zero &&
        value.position >= value.duration - const Duration(milliseconds: 400);
    if (!_completedEmitted &&
        value.isInitialized &&
        !value.isPlaying &&
        nearEnd) {
      _completedEmitted = true;
      AppLogger.session('COMPLETED session=$sessionId episode=${episode.id}');
      _emit(phase: PlaybackPhase.completed);
      onCompleted(episode.id);
      return;
    }

    final phase = value.isBuffering
        ? PlaybackPhase.buffering
        : value.isPlaying
            ? PlaybackPhase.playing
            : PlaybackPhase.idle;

    _emit(
      phase: phase,
      position: value.position,
      duration: value.duration,
      isPlaying: value.isPlaying,
      buffered: value.buffered.isEmpty ? Duration.zero : value.buffered.last.end,
    );
  }

  Future<void> _handlePlaybackFailure(Object error) async {
    if (_retired || _recoveryInFlight || _awaitingManualRetry) return;
    _lastError = error.toString();

    if (_autoRetryCount >= AppConstants.maxAutoRetries) {
      _enterManualRetry();
      onFatal(error);
      return;
    }

    _emit(phase: PlaybackPhase.waitingForNetwork, lastError: _lastError);
    _beginAutoRetry();
  }

  void _emit({
    PlaybackPhase? phase,
    Duration? position,
    Duration? duration,
    bool? isPlaying,
    Duration? buffered,
    String? lastError,
    Duration? resumedFrom,
    bool clearError = false,
  }) {
    if (_retired) return;
    final controller = _controller;
    final value = controller?.value;
    onTelemetry(
      PlaybackTelemetry(
        sessionId: sessionId,
        episodeId: episode.id,
        phase: phase ??
            (value?.isBuffering == true
                ? PlaybackPhase.buffering
                : value?.isPlaying == true
                    ? PlaybackPhase.playing
                    : PlaybackPhase.idle),
        position: position ?? value?.position ?? Duration.zero,
        duration: duration ?? value?.duration ?? Duration.zero,
        isPlaying: isPlaying ?? value?.isPlaying ?? false,
        buffered: buffered ??
            (value == null || value.buffered.isEmpty
                ? Duration.zero
                : value.buffered.last.end),
        autoRetryCount: _autoRetryCount,
        maxAutoRetries: AppConstants.maxAutoRetries,
        stallCount: _stallCount,
        totalStall: _totalStall +
            (_stallStartedAt == null
                ? Duration.zero
                : DateTime.now().difference(_stallStartedAt!)),
        firstFrameAt: _firstFrameAt,
        playbackStartedAt: _playbackStartedAt,
        lastError: clearError ? null : (lastError ?? _lastError),
        resumedFrom: resumedFrom,
        estimatedBandwidthHint: _bandwidthHint,
      ),
    );
  }
}
