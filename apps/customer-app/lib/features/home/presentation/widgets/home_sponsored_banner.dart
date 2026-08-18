import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(12),
        vertical: r.rh(10),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.homeNavy,
            AppColors.homeNavy.withValues(alpha: 0.88),
          ],
        ),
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
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(8),
                  vertical: r.rh(3),
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(r.radiusXl),
                ),
                child: Text(
                  data.badgeLabel,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(9),
                    fontWeight: FontWeight.w800,
                    color: AppColors.homeNavy,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(6),
                  vertical: r.rh(2),
                ),
                decoration: BoxDecoration(
                  color: AppColors.brandOrange,
                  borderRadius: BorderRadius.circular(r.radiusSm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.clock,
                      size: r.sp(10),
                      color: Colors.white,
                    ),
                    HGapPx(4),
                    Text(
                      '10 MINS',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(9),
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          VGapPx(8),
          Text(
            data.headline,
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          if (data.subtitle != null) ...[
            VGapPx(3),
            Text(
              data.subtitle!,
              style: GoogleFonts.inter(
                fontSize: r.sp(10),
                fontWeight: FontWeight.w400,
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
          ],
          if (data.ctaLabel != null && data.promoCode != null) ...[
            VGapPx(8),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(10),
                vertical: r.rh(5),
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(r.radiusMd),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${data.ctaLabel!}: ',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(10),
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  Text(
                    data.promoCode!,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w800,
                      color: AppColors.brandOrange,
                    ),
                  ),
                ],
              ),
            ),
          ],
          VGapPx(8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Dot(active: true, r: r),
              HGapPx(4),
              _Dot(active: false, r: r),
              HGapPx(4),
              _Dot(active: false, r: r),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.active, required this.r});

  final bool active;
  final AppResponsive r;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: active ? r.rw(14) : r.rw(5),
      height: r.rw(5),
      decoration: BoxDecoration(
        color: active
            ? Colors.white
            : Colors.white.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(r.rw(999)),
      ),
    );
  }
}
