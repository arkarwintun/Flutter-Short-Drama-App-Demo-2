enum PlaybackPhase {
  idle,
  preparing,
  playing,
  buffering,
  waitingForNetwork,
  retrying,
  needsManualRetry,
  completed,
  locked,
  error,
}

class PlaybackTelemetry {
  const PlaybackTelemetry({
    required this.sessionId,
    required this.episodeId,
    required this.phase,
    required this.position,
    required this.duration,
    required this.isPlaying,
    required this.buffered,
    required this.autoRetryCount,
    required this.maxAutoRetries,
    required this.stallCount,
    required this.totalStall,
    this.firstFrameAt,
    this.playbackStartedAt,
    this.lastError,
    this.resumedFrom,
    this.estimatedBandwidthHint,
  });

  final String sessionId;
  final String episodeId;
  final PlaybackPhase phase;
  final Duration position;
  final Duration duration;
  final bool isPlaying;
  final Duration buffered;
  final int autoRetryCount;
  final int maxAutoRetries;
  final int stallCount;
  final Duration totalStall;
  final DateTime? firstFrameAt;
  final DateTime? playbackStartedAt;
  final String? lastError;
  final Duration? resumedFrom;
  final String? estimatedBandwidthHint;

  Duration? get timeToFirstFrame {
    if (playbackStartedAt == null || firstFrameAt == null) return null;
    return firstFrameAt!.difference(playbackStartedAt!);
  }

  PlaybackTelemetry copyWith({
    String? sessionId,
    String? episodeId,
    PlaybackPhase? phase,
    Duration? position,
    Duration? duration,
    bool? isPlaying,
    Duration? buffered,
    int? autoRetryCount,
    int? maxAutoRetries,
    int? stallCount,
    Duration? totalStall,
    DateTime? firstFrameAt,
    DateTime? playbackStartedAt,
    String? lastError,
    Duration? resumedFrom,
    String? estimatedBandwidthHint,
    bool clearError = false,
  }) {
    return PlaybackTelemetry(
      sessionId: sessionId ?? this.sessionId,
      episodeId: episodeId ?? this.episodeId,
      phase: phase ?? this.phase,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      isPlaying: isPlaying ?? this.isPlaying,
      buffered: buffered ?? this.buffered,
      autoRetryCount: autoRetryCount ?? this.autoRetryCount,
      maxAutoRetries: maxAutoRetries ?? this.maxAutoRetries,
      stallCount: stallCount ?? this.stallCount,
      totalStall: totalStall ?? this.totalStall,
      firstFrameAt: firstFrameAt ?? this.firstFrameAt,
      playbackStartedAt: playbackStartedAt ?? this.playbackStartedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
      resumedFrom: resumedFrom ?? this.resumedFrom,
      estimatedBandwidthHint:
          estimatedBandwidthHint ?? this.estimatedBandwidthHint,
    );
  }

  static PlaybackTelemetry empty({
    required String sessionId,
    required String episodeId,
    required int maxAutoRetries,
  }) {
    return PlaybackTelemetry(
      sessionId: sessionId,
      episodeId: episodeId,
      phase: PlaybackPhase.idle,
      position: Duration.zero,
      duration: Duration.zero,
      isPlaying: false,
      buffered: Duration.zero,
      autoRetryCount: 0,
      maxAutoRetries: maxAutoRetries,
      stallCount: 0,
      totalStall: Duration.zero,
    );
  }
}
