import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomeQuickSearchChip extends StatelessWidget {
  const HomeQuickSearchChip({
    super.key,
    required this.label,
    this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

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
            vertical: r.rh(10),
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusXl),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: r.rw(6),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.search,
                size: r.sp(12),
                color: AppColors.homeNavActive,
              ),
              HGapPx(6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeQuickSearches extends StatelessWidget {
  const HomeQuickSearches({
    super.key,
    this.onSearchTap,
  });

  final ValueChanged<String>? onSearchTap;

  static const _searches = [
    'AC repair near me',
    'Part-time job near me',
    'Cheap hotels near me',
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: r.screenPadding.copyWith(top: 0, bottom: 0),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(r.rw(6)),
                decoration: BoxDecoration(
                  color: AppColors.brandOrange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(r.radiusSm),
                ),
                child: Icon(
                  LucideIcons.zap,
                  size: r.sp(14),
                  color: AppColors.brandOrange,
                ),
              ),
              HGapPx(8),
              Text(
                'Popular right now',
                style: GoogleFonts.inter(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        VGapPx(10),
        SizedBox(
          height: r.rh(42),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            itemCount: _searches.length,
            separatorBuilder: (_, _) => HGapPx(8),
            itemBuilder: (context, index) {
              final label = _searches[index];
              return HomeQuickSearchChip(
                label: label,
                onTap: () => onSearchTap?.call(label),
              );
            },
          ),
        ),
      ],
    );
  }
}
