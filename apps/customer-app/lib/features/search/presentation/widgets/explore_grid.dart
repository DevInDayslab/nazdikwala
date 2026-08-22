import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/search_mock_data.dart';
import '../../data/search_models.dart';
import 'explore_tile.dart';

class ExploreGrid extends StatelessWidget {
  const ExploreGrid({
    super.key,
    required this.tiles,
    required this.selectedChip,
    required this.onChipSelected,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.onTileTap,
  });

  final List<ExploreTile> tiles;
  final ExploreChipId selectedChip;
  final ValueChanged<ExploreChipId> onChipSelected;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final ValueChanged<ExploreTile>? onTileTap;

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
              ? const Center(child: CircularProgressIndicator())
              : errorMessage != null
              ? _ExploreError(message: errorMessage!, onRetry: onRetry)
              : tiles.isEmpty
              ? const _ExploreEmpty()
              : ListView.builder(
                  key: const Key('explore-grid'),
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.only(bottom: r.rh(12)),
                  itemCount: tiles.length,
                  itemBuilder: (context, index) {
                    final tile = tiles[index];
                    return ExplorePostCard(
                      key: Key('explore-tile-${tile.id}'),
                      tile: tile,
                      onTap: () => onTileTap?.call(tile),
                    );
                  },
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
            Icon(
              LucideIcons.wifiOff,
              size: r.sp(32),
              color: AppColors.error,
            ),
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
