import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import 'home_trust_row.dart';

class HomeTrustBanner extends StatelessWidget {
  const HomeTrustBanner({
    super.key,
    required this.headline,
  });

  final String headline;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(16),
        vertical: r.rh(16),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: r.rw(10),
            offset: Offset(0, r.rh(3)),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            headline,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
          VGapPx(14),
          const HomeTrustRow(compact: true),
        ],
      ),
    );
  }
}
