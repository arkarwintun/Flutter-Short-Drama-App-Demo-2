import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../catalog/domain/entities/series_catalog.dart';
import '../../domain/entities/playback_telemetry.dart';

Future<void> showPlaybackStatsSheet({
  required BuildContext context,
  required PlaybackTelemetry telemetry,
  required Episode episode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) {
      final ttff = telemetry.timeToFirstFrame;
      final session = telemetry.sessionId.length <= 8
          ? telemetry.sessionId
          : telemetry.sessionId.substring(0, 8);

      return Container(
        margin: const EdgeInsets.all(10),
        padding: EdgeInsets.fromLTRB(
          18,
          14,
          18,
          18 + MediaQuery.paddingOf(context).bottom,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF121212),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Playback stats',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${episode.displayLabel} · ${episode.title}',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StatChip(label: 'Phase', value: telemetry.phase.name),
                _StatChip(label: 'Session', value: session),
                _StatChip(
                  label: 'Position',
                  value: formatClock(telemetry.position),
                ),
                _StatChip(
                  label: 'TTFF',
                  value: ttff == null ? '—' : formatCompactDuration(ttff),
                ),
                _StatChip(label: 'Stalls', value: '${telemetry.stallCount}'),
                _StatChip(
                  label: 'Stall time',
                  value: formatCompactDuration(telemetry.totalStall),
                ),
                _StatChip(
                  label: 'Retries',
                  value:
                      '${telemetry.autoRetryCount}/${telemetry.maxAutoRetries}',
                ),
              ],
            ),
            if (episode.renditions.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'HLS renditions',
                style: TextStyle(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              ...episode.renditions.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '${r.name} · ${(r.bandwidthBps / 1000).toStringAsFixed(0)} kbps · ${r.resolution}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'In a proxy, low ladder is usually url_2; high is url_0 / url_8.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label  $value',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
