import 'package:flutter_test/flutter_test.dart';
import 'package:orchard/features/player/domain/entities/playback_telemetry.dart';

void main() {
  group('PlaybackTelemetry', () {
    test('empty factory starts idle with zero counters', () {
      final telemetry = PlaybackTelemetry.empty(
        sessionId: 'abc',
        episodeId: 'ep1',
        maxAutoRetries: 3,
      );

      expect(telemetry.phase, PlaybackPhase.idle);
      expect(telemetry.stallCount, 0);
      expect(telemetry.autoRetryCount, 0);
      expect(telemetry.maxAutoRetries, 3);
      expect(telemetry.timeToFirstFrame, isNull);
    });

    test('timeToFirstFrame is difference of start and first frame', () {
      final started = DateTime.parse('2026-12-02T12:00:00.000Z');
      final first = started.add(const Duration(milliseconds: 850));
      final telemetry = PlaybackTelemetry.empty(
        sessionId: 'abc',
        episodeId: 'ep1',
        maxAutoRetries: 3,
      ).copyWith(
        playbackStartedAt: started,
        firstFrameAt: first,
        phase: PlaybackPhase.playing,
      );

      expect(telemetry.timeToFirstFrame, const Duration(milliseconds: 850));
    });

    test('copyWith can clear error', () {
      final telemetry = PlaybackTelemetry.empty(
        sessionId: 'abc',
        episodeId: 'ep1',
        maxAutoRetries: 3,
      ).copyWith(lastError: 'timeout');

      expect(telemetry.lastError, 'timeout');
      expect(telemetry.copyWith(clearError: true).lastError, isNull);
    });
  });
}
