import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomeQuickSearchChip extends StatelessWidget {
  const HomeQuickSearchChip({
    super.key,
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(14),
        vertical: r.rh(9),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusXl),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: r.sp(12),
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class HomeQuickSearches extends StatelessWidget {
  const HomeQuickSearches({super.key});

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
              Icon(
                LucideIcons.zap,
                size: r.sp(14),
                color: AppColors.brandOrange,
              ),
              HGapPx(6),
              Text(
                'Quick searches',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        VGapPx(10),
        SizedBox(
          height: r.rh(38),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            itemCount: _searches.length,
            separatorBuilder: (_, _) => HGapPx(8),
            itemBuilder: (context, index) {
              return HomeQuickSearchChip(label: _searches[index]);
            },
          ),
        ),
      ],
    );
  }
}
