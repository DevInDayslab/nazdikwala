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
  });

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

    return SizedBox(
      height: r.rh(38),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: r.screenPadding.copyWith(top: 0, bottom: 0),
        itemCount: _filters.length,
        separatorBuilder: (_, _) => HGapPx(8),
        itemBuilder: (context, index) {
          final (type, label, icon) = _filters[index];
          final isSelected = selected == type;

          return GestureDetector(
            onTap: () => onSelected(type),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(14),
                vertical: r.rh(8),
              ),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.homeNavActive : AppColors.surface,
                borderRadius: BorderRadius.circular(r.radiusXl),
                border: Border.all(
                  color: isSelected
                      ? AppColors.homeNavActive
                      : AppColors.border,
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
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.textPrimary,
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

class ShopsQuickFilterChips extends StatelessWidget {
  const ShopsQuickFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ShopsQuickFilterType selected;
  final ValueChanged<ShopsQuickFilterType> onSelected;

  static const _filters = [
    (ShopsQuickFilterType.quickFilters, 'Quick Filters'),
    (ShopsQuickFilterType.openNow, 'Open Now'),
    (ShopsQuickFilterType.underOneKm, 'Under 1 km'),
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      height: r.rh(34),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: r.screenPadding.copyWith(top: 0, bottom: 0),
        itemCount: _filters.length,
        separatorBuilder: (_, _) => HGapPx(8),
        itemBuilder: (context, index) {
          final (type, label) = _filters[index];
          final isSelected = selected == type;
          final isPrimary = type == ShopsQuickFilterType.quickFilters;

          return GestureDetector(
            onTap: () => onSelected(type),
            child: Container(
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
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w600,
                  color: isPrimary
                      ? AppColors.brandOrange
                      : AppColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
