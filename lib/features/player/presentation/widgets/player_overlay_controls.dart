import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/playback_telemetry.dart';

class PlayerOverlayControls extends StatelessWidget {
  const PlayerOverlayControls({
    super.key,
    required this.controller,
    required this.telemetry,
    required this.visible,
    required this.onTogglePlay,
    required this.onRetry,
    required this.onSeekBack,
    required this.onSeekForward,
  });

  final VideoPlayerController? controller;
  final PlaybackTelemetry telemetry;
  final bool visible;
  final VoidCallback onTogglePlay;
  final VoidCallback onRetry;
  final VoidCallback onSeekBack;
  final VoidCallback onSeekForward;

  @override
  Widget build(BuildContext context) {
    final needsRetry = telemetry.phase == PlaybackPhase.needsManualRetry ||
        telemetry.phase == PlaybackPhase.error;
    final waiting = telemetry.phase == PlaybackPhase.waitingForNetwork ||
        telemetry.phase == PlaybackPhase.retrying ||
        telemetry.phase == PlaybackPhase.preparing ||
        telemetry.phase == PlaybackPhase.buffering;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (waiting)
          ColoredBox(
            color: Colors.black.withValues(alpha: 0.28),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 34,
                    height: 34,
                    child: CircularProgressIndicator(
                      color: AppColors.accent,
                      strokeWidth: 3,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    switch (telemetry.phase) {
                      PlaybackPhase.waitingForNetwork =>
                        'Waiting for network…',
                      PlaybackPhase.retrying =>
                        'Retrying (${telemetry.autoRetryCount}/${telemetry.maxAutoRetries})…',
                      PlaybackPhase.preparing => 'Preparing stream…',
                      _ => 'Buffering…',
                    },
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (needsRetry)
          ColoredBox(
            color: Colors.black.withValues(alpha: 0.62),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded,
                        color: AppColors.warning, size: 40),
                    const SizedBox(height: 12),
                    const Text(
                      'Playback interrupted',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      telemetry.lastError ??
                          'Automatic recovery ran out. Tap retry to resume near the stalled position.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        IgnorePointer(
          ignoring: !visible,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: visible ? 1 : 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.35),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.72),
                  ],
                  stops: const [0, 0.45, 1],
                ),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _RoundIconButton(
                          icon: Icons.replay_10_rounded,
                          onTap: onSeekBack,
                        ),
                        const SizedBox(width: 18),
                        _RoundIconButton(
                          icon: telemetry.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 64,
                          onTap: onTogglePlay,
                        ),
                        const SizedBox(width: 18),
                        _RoundIconButton(
                          icon: Icons.forward_10_rounded,
                          onTap: onSeekForward,
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 8,
                    child: Column(
                      children: [
                        if (controller != null &&
                            controller!.value.isInitialized)
                          VideoProgressIndicator(
                            controller!,
                            allowScrubbing: true,
                            padding: const EdgeInsets.only(bottom: 8),
                            colors: const VideoProgressColors(
                              playedColor: AppColors.accent,
                              bufferedColor: Colors.white38,
                              backgroundColor: Colors.white12,
                            ),
                          ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${formatClock(telemetry.position)} / ${formatClock(telemetry.duration)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.size = 48,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.35),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: Colors.white, size: size * 0.48),
        ),
      ),
    );
  }
}
