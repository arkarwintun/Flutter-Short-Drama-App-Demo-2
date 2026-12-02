import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/logging/evidence_log.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/media_cache.dart';
import '../../../entitlement/domain/entities/entitlement_state.dart';
import '../../../entitlement/presentation/providers/entitlement_providers.dart';
import '../../../player/presentation/pages/player_page.dart';
import '../../domain/entities/series_catalog.dart';
import '../providers/catalog_providers.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(seriesCatalogProvider);
    final entitlements = ref.watch(entitlementControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: catalog.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.accent),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Failed to load catalog.\n$error'),
          ),
        ),
        data: (series) {
          final entitlementState =
              entitlements.valueOrNull ?? const EntitlementState();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _SeriesHero(
                  series: series,
                  onPlay: () => _openPlayer(context, series.trailer.id),
                  onContinue: () => _openPlayer(context, 'ep1'),
                  onMenuAction: (action) async {
                    switch (action) {
                      case 'clear_purchases':
                        await ref
                            .read(entitlementControllerProvider.notifier)
                            .reset();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Purchases cleared.'),
                            ),
                          );
                        }
                      case 'clear_cache':
                        final deleted = await MediaCache.clear();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Cleared $deleted cache files. Reopen Episode 1 for a cold start.',
                              ),
                            ),
                          );
                        }
                      case 'copy_logs':
                        await EvidenceLog.copyToClipboard();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Playback log copied.'),
                            ),
                          );
                        }
                      case 'prepare_network':
                        await EvidenceLog.clearFile();
                        await MediaCache.clear();
                        await EvidenceLog.marker(
                          'prepare',
                          'cache_and_log_cleared',
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Cache and log cleared. Open Episode 1 when ready.',
                              ),
                            ),
                          );
                        }
                    }
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    'Episodes',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 210,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    scrollDirection: Axis.horizontal,
                    itemCount: series.playlist.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final episode = series.playlist[index];
                      final locked = !entitlementState.hasAccess(
                        episodeId: episode.id,
                        isFree: episode.isFree,
                      );
                      return _PosterRailCard(
                        episode: episode,
                        locked: locked,
                        onTap: () => _openPlayer(context, episode.id),
                      );
                    },
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                sliver: SliverList.separated(
                  itemCount: series.playlist.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final episode = series.playlist[index];
                    final locked = !entitlementState.hasAccess(
                      episodeId: episode.id,
                      isFree: episode.isFree,
                    );
                    return _EpisodeRow(
                      episode: episode,
                      locked: locked,
                      onTap: () => _openPlayer(context, episode.id),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openPlayer(BuildContext context, String episodeId) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) =>
            PlayerPage(initialEpisodeId: episodeId),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }
}

class _SeriesHero extends StatelessWidget {
  const _SeriesHero({
    required this.series,
    required this.onPlay,
    required this.onContinue,
    required this.onMenuAction,
  });

  final SeriesCatalog series;
  final VoidCallback onPlay;
  final VoidCallback onContinue;
  final ValueChanged<String> onMenuAction;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.62,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            series.backdropUrl,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                const ColoredBox(color: AppColors.canvas),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66000000),
                  Color(0x00000000),
                  Color(0xCC050505),
                  Color(0xFF050505),
                ],
                stops: [0, 0.35, 0.72, 1],
              ),
            ),
          ),
          Positioned(
            top: top + 8,
            left: 16,
            right: 8,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppConstants.appName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                        ),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                  color: AppColors.card,
                  onSelected: onMenuAction,
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'prepare_network',
                      child: Text('Reset cache & logs'),
                    ),
                    PopupMenuItem(
                      value: 'clear_cache',
                      child: Text('Clear media cache'),
                    ),
                    PopupMenuItem(
                      value: 'copy_logs',
                      child: Text('Copy playback log'),
                    ),
                    PopupMenuItem(
                      value: 'clear_purchases',
                      child: Text('Clear purchases'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  series.genre.toUpperCase(),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.gold,
                        letterSpacing: 1.1,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  series.title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  series.tagline,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onPlay,
                        icon: const Icon(Icons.play_arrow_rounded, size: 26),
                        label: const Text('Play Trailer'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onContinue,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          side: BorderSide.none,
                        ),
                        icon: const Icon(Icons.play_circle_outline_rounded),
                        label: const Text('Episode 1'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterRailCard extends StatelessWidget {
  const _PosterRailCard({
    required this.episode,
    required this.locked,
    required this.onTap,
  });

  final Episode episode;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 118,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      episode.posterUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const ColoredBox(color: AppColors.elevated),
                    ),
                    if (locked)
                      ColoredBox(
                        color: Colors.black.withValues(alpha: 0.55),
                        child: const Center(
                          child: Icon(Icons.lock_rounded, color: Colors.white),
                        ),
                      ),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: locked
                              ? Colors.black87
                              : AppColors.accent.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          locked
                              ? 'LOCK'
                              : episode.isTrailer
                                  ? 'TRAILER'
                                  : 'EP ${episode.number}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              episode.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Text(
              locked
                  ? formatPrice(
                      cents: episode.priceCents,
                      currency: episode.currency,
                    )
                  : episode.isFree
                      ? 'Free'
                      : 'Owned',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: locked ? AppColors.warning : AppColors.textMuted,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow({
    required this.episode,
    required this.locked,
    required this.onTap,
  });

  final Episode episode;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 74,
                  height: 98,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        episode.posterUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const ColoredBox(color: AppColors.elevated),
                      ),
                      if (locked)
                        ColoredBox(
                          color: Colors.black.withValues(alpha: 0.45),
                          child: const Icon(Icons.lock_rounded,
                              color: Colors.white, size: 20),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      episode.displayLabel,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppColors.accent,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      episode.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      episode.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                    ),
                    const SizedBox(height: 8),
                    _Pill(
                      label: locked
                          ? 'Locked'
                          : episode.isFree
                              ? 'Free'
                              : 'Owned',
                      color: locked ? AppColors.warning : AppColors.success,
                    ),
                  ],
                ),
              ),
              Icon(
                locked ? Icons.lock_outline_rounded : Icons.play_circle_fill,
                color: locked ? AppColors.lock : AppColors.accent,
                size: 28,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
