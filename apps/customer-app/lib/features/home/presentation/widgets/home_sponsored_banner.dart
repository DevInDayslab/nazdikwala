import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';

class HomeSponsoredBanner extends StatelessWidget {
  const HomeSponsoredBanner({
    super.key,
    required this.data,
  });

  final HomeSponsoredBannerData data;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.homeNavy,
        borderRadius: BorderRadius.circular(r.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.homeNavy.withValues(alpha: 0.2),
            blurRadius: r.rw(10),
            offset: Offset(0, r.rh(4)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(10),
              vertical: r.rh(4),
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(r.radiusXl),
            ),
            child: Text(
              data.badgeLabel,
              style: GoogleFonts.inter(
                fontSize: r.sp(10),
                fontWeight: FontWeight.w800,
                color: AppColors.homeNavy,
                letterSpacing: 0.4,
              ),
            ),
          ),
          VGapPx(12),
          Text(
            data.headline,
            style: GoogleFonts.inter(
              fontSize: r.sp(18),
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
