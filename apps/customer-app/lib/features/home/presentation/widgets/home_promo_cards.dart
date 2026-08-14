import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomePromoCards extends StatelessWidget {
  const HomePromoCards({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Expanded(child: _NearYouCard()),
            HGapPx(10),
            const Expanded(child: _GoBeyondCard()),
          ],
        ),
      ),
    );
  }
}

class _NearYouCard extends StatelessWidget {
  const _NearYouCard();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.all(r.rw(12)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(6),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            right: r.rw(-4),
            bottom: r.rh(-4),
            child: Icon(
              LucideIcons.navigation,
              size: r.sp(44),
              color: AppColors.promoGreen.withValues(alpha: 0.12),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(7),
                      vertical: r.rh(2),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.promoGreenBg,
                      borderRadius: BorderRadius.circular(r.radiusSm),
                    ),
                    child: Text(
                      'FREE',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(9),
                        fontWeight: FontWeight.w800,
                        color: AppColors.promoGreen,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  VGapPx(6),
                  Text(
                    'Near You',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    'Everything around you',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(10),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.only(top: r.rh(8)),
                child: Text(
                  'Explore Now →',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w700,
                    color: AppColors.promoGreen,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoBeyondCard extends StatelessWidget {
  const _GoBeyondCard();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.all(r.rw(12)),
      decoration: BoxDecoration(
        color: AppColors.homeNavy,
        borderRadius: BorderRadius.circular(r.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.homeNavy.withValues(alpha: 0.25),
            blurRadius: r.rw(10),
            offset: Offset(0, r.rh(4)),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            right: r.rw(-2),
            bottom: r.rh(-2),
            child: Icon(
              LucideIcons.globe,
              size: r.sp(44),
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(7),
                      vertical: r.rh(2),
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(r.radiusSm),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'PRO',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(9),
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        HGapPx(3),
                        Icon(
                          LucideIcons.lock,
                          size: r.sp(9),
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ],
                    ),
                  ),
                  VGapPx(6),
                  Text(
                    'Go Beyond',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    'Search whole cities',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(10),
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.65),
                      height: 1.25,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.only(top: r.rh(8)),
                child: Text(
                  'Explore Global →',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandOrange,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
