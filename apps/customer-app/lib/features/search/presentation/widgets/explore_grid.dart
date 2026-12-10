import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/search_mock_data.dart';
import '../../data/search_models.dart';
import 'explore_tile.dart';
import 'search_premium_card.dart';

class ExploreGrid extends StatelessWidget {
  const ExploreGrid({
    super.key,
    required this.tiles,
    required this.selectedChip,
    required this.onChipSelected,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.onRefresh,
    this.onTileTap,
    this.showViewMore = false,
    this.onViewMore,
  });

  final List<ExploreTile> tiles;
  final ExploreChipId selectedChip;
  final ValueChanged<ExploreChipId> onChipSelected;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final Future<void> Function()? onRefresh;
  final ValueChanged<ExploreTile>? onTileTap;
  final bool showViewMore;
  final VoidCallback? onViewMore;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      children: [
        _ExploreChips(
          selectedChip: selectedChip,
          onChipSelected: onChipSelected,
        ),
        Expanded(
          child: isLoading
              ? const ExploreSkeletonList()
              : errorMessage != null
              ? _ExploreError(message: errorMessage!, onRetry: onRetry)
              : RefreshIndicator(
                  color: AppColors.homeNavActive,
                  onRefresh: onRefresh ?? () async {},
                  child: tiles.isEmpty
                      ? CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          slivers: const [
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: _ExploreEmpty(),
                            ),
                          ],
                        )
                      : ListView.builder(
                          key: const Key('explore-grid'),
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: EdgeInsets.only(
                            bottom:
                                r.rh(12) + MediaQuery.paddingOf(context).bottom,
                          ),
                          itemCount: tiles.length + (showViewMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index >= tiles.length) {
                              return Padding(
                                padding: EdgeInsets.only(top: r.rh(4)),
                                child: SearchPremiumCard(
                                  onUnlockPremium: onViewMore,
                                ),
                              );
                            }
                            final tile = tiles[index];
                            return ExplorePostCard(
                              key: Key('explore-tile-${tile.id}'),
                              tile: tile,
                              onTap: () => onTileTap?.call(tile),
                            );
                          },
                        ),
                ),
        ),
      ],
    );
  }
}

class _ExploreChips extends StatelessWidget {
  const _ExploreChips({
    required this.selectedChip,
    required this.onChipSelected,
  });

  final ExploreChipId selectedChip;
  final ValueChanged<ExploreChipId> onChipSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      height: r.rh(44),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(r.rw(12), r.rh(6), r.rw(12), r.rh(8)),
        itemCount: SearchMockData.exploreChips.length,
        separatorBuilder: (context, index) => HGapPx(8),
        itemBuilder: (context, index) {
          final chip = SearchMockData.exploreChips[index];
          final selected = chip.id == selectedChip;
          return GestureDetector(
            onTap: () => onChipSelected(chip.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(14),
                vertical: r.rh(7),
              ),
              decoration: BoxDecoration(
                color: selected ? AppColors.homeNavy : AppColors.surface,
                borderRadius: BorderRadius.circular(r.rw(20)),
                border: Border.all(
                  color: selected ? AppColors.homeNavy : AppColors.border,
                ),
              ),
              child: Text(
                chip.label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textPrimary,
                  height: 1.1,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ExploreSkeletonList extends StatelessWidget {
  const ExploreSkeletonList({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return ListView.builder(
      key: const Key('explore-skeleton'),
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        bottom: r.rh(12) + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: 4,
      itemBuilder: (context, index) => const _ExploreSkeletonCard(),
    );
  }
}

class _ExploreSkeletonCard extends StatefulWidget {
  const _ExploreSkeletonCard();

  @override
  State<_ExploreSkeletonCard> createState() => _ExploreSkeletonCardState();
}

class _ExploreSkeletonCardState extends State<_ExploreSkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusLg);

    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
      child: Padding(
        padding: EdgeInsets.fromLTRB(r.rw(12), r.rh(6), r.rw(12), r.rh(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: r.rw(36),
                  height: r.rw(36),
                  decoration: const BoxDecoration(
                    color: AppColors.border,
                    shape: BoxShape.circle,
                  ),
                ),
                HGapPx(10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: r.rh(12),
                        width: r.rw(140),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      VGapPx(8),
                      Container(
                        height: r.rh(10),
                        width: r.rw(88),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            VGapPx(10),
            ClipRRect(
              borderRadius: radius,
              child: Column(
                children: [
                  ColoredBox(
                    color: AppColors.background,
                    child: SizedBox(width: double.infinity, height: r.rh(280)),
                  ),
                  const ColoredBox(
                    color: AppColors.homeNavy,
                    child: SizedBox(width: double.infinity, height: 44),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExploreEmpty extends StatelessWidget {
  const _ExploreEmpty();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.mapPinOff,
              size: r.sp(32),
              color: AppColors.textMuted,
            ),
            VGapPx(12),
            Text(
              'Nothing nearby in this category.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(6),
            Text(
              'Try another filter or search for a shop or product.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExploreError extends StatelessWidget {
  const _ExploreError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.wifiOff, size: r.sp(32), color: AppColors.error),
            VGapPx(12),
            Text(
              'Couldn’t load nearby places',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
            if (onRetry != null) ...[
              VGapPx(16),
              TextButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ],
        ),
      ),
    );
  }
}
