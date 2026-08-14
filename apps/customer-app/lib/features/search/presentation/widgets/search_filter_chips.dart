import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/search_models.dart';

class SearchFilterChips extends StatelessWidget {
  const SearchFilterChips({
    super.key,
    required this.filters,
    required this.onRemove,
  });

  final List<SearchFilterChipData> filters;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    if (filters.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: r.rh(36),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: r.screenPadding.copyWith(top: 0, bottom: 0),
        itemCount: filters.length,
        separatorBuilder: (_, _) => HGapPx(8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          return _FilterChip(
            label: filter.label,
            onRemove: () => onRemove(filter.id),
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.onRemove,
  });

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(12),
        vertical: r.rh(7),
      ),
      decoration: BoxDecoration(
        color: AppColors.searchChipBg,
        borderRadius: BorderRadius.circular(r.radiusXl),
        border: Border.all(
          color: AppColors.searchChipText.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w600,
              color: AppColors.searchChipText,
            ),
          ),
          HGapPx(6),
          GestureDetector(
            onTap: onRemove,
            child: Icon(
              LucideIcons.x,
              size: r.sp(12),
              color: AppColors.searchChipText,
            ),
          ),
        ],
      ),
    );
  }
}
