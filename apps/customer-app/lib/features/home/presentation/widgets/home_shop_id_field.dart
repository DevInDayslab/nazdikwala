import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomeShopIdField extends StatelessWidget {
  const HomeShopIdField({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(6),
        vertical: r.rh(6),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusXl),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: r.rw(40),
            height: r.rw(40),
            decoration: BoxDecoration(
              color: AppColors.brandOrange,
              borderRadius: BorderRadius.circular(r.radiusSm),
            ),
            alignment: Alignment.center,
            child: Text(
              'ID',
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          HGapPx(12),
          Expanded(
            child: Text(
              'Enter Shop ID',
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Container(
            width: r.rw(40),
            height: r.rw(40),
            decoration: const BoxDecoration(
              color: AppColors.brandOrange,
              shape: BoxShape.circle,
            ),
            child: Icon(
              LucideIcons.arrowRight,
              size: r.iconSm,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
