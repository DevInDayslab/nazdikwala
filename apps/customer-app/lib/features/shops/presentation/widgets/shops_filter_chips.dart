import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/shops_models.dart';

class ShopsFilterChips extends StatelessWidget {
  const ShopsFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
    this.showDeals = true,
  });

  final bool showDeals;
  final ShopsFilterType selected;
  final ValueChanged<ShopsFilterType> onSelected;

  static const _filters = [
    (ShopsFilterType.nearby, 'Nearby', LucideIcons.mapPin),
    (ShopsFilterType.topRated, 'Top Rated', LucideIcons.star),
    (ShopsFilterType.favorites, 'Favorites', LucideIcons.heart),
    (ShopsFilterType.deals, 'Deals', LucideIcons.tag),
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final filters = [
      for (final f in _filters)
        if (showDeals || f.$1 != ShopsFilterType.deals || selected == f.$1) f,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: [
          for (var i = 0; i < filters.length; i++) ...[
            if (i > 0) HGapPx(8),
            _FilterChip(
              label: filters[i].$2,
              icon: filters[i].$3,
              isSelected: selected == filters[i].$1,
              onTap: () => onSelected(filters[i].$1),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusXl),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(8),
          ),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.homeNavActive : AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusXl),
            border: Border.all(
              color: isSelected ? AppColors.homeNavActive : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: r.sp(14),
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
              HGapPx(6),
              Text(
                label,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShopsQuickFilterChips extends StatelessWidget {
  const ShopsQuickFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final Set<ShopsQuickFilterType> selected;
  final ValueChanged<ShopsQuickFilterType> onSelected;

  static const _filters = [
    (ShopsQuickFilterType.quickFilters, 'Clear'),
    (ShopsQuickFilterType.openNow, 'Open Now'),
    (ShopsQuickFilterType.underOneKm, 'Under 1 km'),
    (ShopsQuickFilterType.lateNight, 'Late Night'),
    (ShopsQuickFilterType.ratingAbove4, '4★ & Above'),
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final filters = [
      for (final f in _filters)
        if (f.$1 != ShopsQuickFilterType.quickFilters || selected.isNotEmpty) f,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: r.homePadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: [
          for (var i = 0; i < filters.length; i++) ...[
            if (i > 0) HGapPx(8),
            _QuickFilterChip(
              label: filters[i].$2,
              type: filters[i].$1,
              isSelected: selected.contains(filters[i].$1),
              onTap: () => onSelected(filters[i].$1),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickFilterChip extends StatelessWidget {
  const _QuickFilterChip({
    required this.label,
    required this.type,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final ShopsQuickFilterType type;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isPrimary = type == ShopsQuickFilterType.quickFilters;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusXl),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(12),
            vertical: r.rh(7),
          ),
          decoration: BoxDecoration(
            color: isPrimary
                ? AppColors.brandOrange.withValues(alpha: 0.12)
                : isSelected
                ? AppColors.border.withValues(alpha: 0.5)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusXl),
            border: Border.all(
              color: isPrimary
                  ? AppColors.brandOrange.withValues(alpha: 0.35)
                  : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.figtree(
              fontSize: r.sp(11),
              fontWeight: FontWeight.w600,
              color: isPrimary
                  ? AppColors.brandOrange
                  : AppColors.textSecondary,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}
