import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../entitlement/domain/entities/entitlement_state.dart';
import '../../../entitlement/presentation/providers/entitlement_providers.dart';
import '../providers/player_controller.dart';
import '../widgets/episode_selector.dart';
import '../widgets/playback_stats_sheet.dart';
import '../widgets/player_overlay_controls.dart';
import '../widgets/unlock_sheet.dart';

class PlayerPage extends ConsumerStatefulWidget {
  const PlayerPage({super.key, required this.initialEpisodeId});

  final String initialEpisodeId;

  @override
  ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends ConsumerState<PlayerPage> {
  bool _unlockPromptVisible = false;
  bool _controlsVisible = true;
  Timer? _hideControlsTimer;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _scheduleHideControls();
  }

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  void _scheduleHideControls() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => _controlsVisible = false);
    });
  }

  void _revealControls() {
    setState(() => _controlsVisible = true);
    _scheduleHideControls();
  }

  @override
  Widget build(BuildContext context) {
    final provider = playerControllerProvider(widget.initialEpisodeId);
    final asyncState = ref.watch(provider);
    final entitlements = ref.watch(entitlementControllerProvider).valueOrNull ??
        const EntitlementState();

    ref.listen(provider, (previous, next) {
      final view = next.valueOrNull;
      if (view == null) return;
      if (view.showUnlockPrompt &&
          view.isLocked &&
          !_unlockPromptVisible &&
          mounted) {
        _openUnlock();
      }
    });

    return Scaffold(
      backgroundColor: Colors.black,
      body: asyncState.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.accent),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Unable to open player.\n$error'),
          ),
        ),
        data: (view) {
          final controller = ref.read(provider.notifier).activeController;
          final locked = view.isLocked;
          final top = MediaQuery.paddingOf(context).top;
          final bottom = MediaQuery.paddingOf(context).bottom;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (_controlsVisible) {
                setState(() => _controlsVisible = false);
              } else {
                _revealControls();
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (!locked &&
                    controller != null &&
                    controller.value.isInitialized)
                  FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: controller.value.size.width == 0
                          ? 9
                          : controller.value.size.width,
                      height: controller.value.size.height == 0
                          ? 16
                          : controller.value.size.height,
                      child: VideoPlayer(controller),
                    ),
                  )
                else
                  _LockedOrPoster(
                    posterUrl: view.selected.posterUrl,
                    locked: locked,
                    title: view.selected.title,
                    onUnlock: _openUnlock,
                  ),
                if (!locked)
                  PlayerOverlayControls(
                    controller: controller,
                    telemetry: view.telemetry,
                    visible: _controlsVisible,
                    onTogglePlay: () {
                      _revealControls();
                      ref.read(provider.notifier).togglePlayPause();
                    },
                    onRetry: () {
                      _revealControls();
                      ref.read(provider.notifier).retry();
                    },
                    onSeekBack: () {
                      _revealControls();
                      ref.read(provider.notifier).seekRelative(
                            const Duration(seconds: -10),
                          );
                    },
                    onSeekForward: () {
                      _revealControls();
                      ref.read(provider.notifier).seekRelative(
                            const Duration(seconds: 10),
                          );
                    },
                  ),
                Positioned(
                  top: top + 4,
                  left: 4,
                  right: 12,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: _controlsVisible || locked ? 1 : 0,
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          color: Colors.white,
                        ),
                        Expanded(
                          child: GestureDetector(
                            onLongPress: () {
                              showPlaybackStatsSheet(
                                context: context,
                                telemetry: view.telemetry,
                                episode: view.selected,
                              );
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  view.series.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${view.selected.displayLabel} · ${view.selected.title}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Playback stats',
                          onPressed: () {
                            showPlaybackStatsSheet(
                              context: context,
                              telemetry: view.telemetry,
                              episode: view.selected,
                            );
                          },
                          icon: const Icon(Icons.insights_outlined),
                          color: Colors.white70,
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.88),
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(0, 28, 0, bottom + 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                view.selected.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 13,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          EpisodeSelector(
                            playlist: view.series.playlist,
                            selectedId: view.selected.id,
                            entitlements: entitlements,
                            onSelected: (id) async {
                              _revealControls();
                              await ref
                                  .read(provider.notifier)
                                  .selectEpisode(id);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openUnlock() async {
    final provider = playerControllerProvider(widget.initialEpisodeId);
    final view = ref.read(provider).valueOrNull;
    if (view == null || view.selected.isFree) return;

    _unlockPromptVisible = true;
    final episodeId = view.selected.id;
    final purchased = await showUnlockSheet(
      context: context,
      episode: view.selected,
      onPurchase: () async {
        await ref.read(provider.notifier).purchaseEpisodeAndPlay(episodeId);
      },
    );
    _unlockPromptVisible = false;

    if (purchased != true && mounted) {
      await ref.read(provider.notifier).dismissUnlockPrompt();
    }
  }
}

class _LockedOrPoster extends StatelessWidget {
  const _LockedOrPoster({
    required this.posterUrl,
    required this.locked,
    required this.title,
    required this.onUnlock,
  });

  final String posterUrl;
  final bool locked;
  final String title;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (posterUrl.isNotEmpty)
          Image.network(
            posterUrl,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                const ColoredBox(color: Colors.black),
          )
        else
          const ColoredBox(color: Colors.black),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.2),
                Colors.black.withValues(alpha: 0.78),
              ],
            ),
          ),
        ),
        if (locked)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24),
                    ),
                    child: const Icon(Icons.lock_rounded,
                        color: Colors.white, size: 34),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Episode locked',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Unlock "$title" to keep watching.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: onUnlock,
                    child: const Text('Unlock to watch'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
