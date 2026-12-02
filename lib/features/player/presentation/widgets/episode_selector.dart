import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../catalog/domain/entities/series_catalog.dart';
import '../../../entitlement/domain/entities/entitlement_state.dart';

class EpisodeSelector extends StatelessWidget {
  const EpisodeSelector({
    super.key,
    required this.playlist,
    required this.selectedId,
    required this.entitlements,
    required this.onSelected,
  });

  final List<Episode> playlist;
  final String selectedId;
  final EntitlementState entitlements;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: playlist.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final episode = playlist[index];
          final selected = episode.id == selectedId;
          final locked = !entitlements.hasAccess(
            episodeId: episode.id,
            isFree: episode.isFree,
          );

          return GestureDetector(
            onTap: () => onSelected(episode.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.accent
                    : Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected
                      ? AppColors.accent
                      : Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    locked
                        ? Icons.lock_rounded
                        : selected
                            ? Icons.graphic_eq_rounded
                            : Icons.play_arrow_rounded,
                    size: 16,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    episode.isTrailer ? 'Trailer' : 'EP ${episode.number}',
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    locked
                        ? 'Locked'
                        : episode.isFree
                            ? 'Free'
                            : 'Owned',
                    style: TextStyle(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.9)
                          : locked
                              ? AppColors.warning
                              : AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
