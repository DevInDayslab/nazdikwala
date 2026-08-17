import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomePromoCards extends StatelessWidget {
  const HomePromoCards({
    super.key,
    this.onNearYouTap,
    this.onGoBeyondTap,
  });

  final VoidCallback? onNearYouTap;
  final VoidCallback? onGoBeyondTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _NearYouCard(onTap: onNearYouTap),
            ),
            HGapPx(10),
            Expanded(
              child: _GoBeyondCard(onTap: onGoBeyondTap),
            ),
          ],
        ),
      ),
    );
  }
}

class _NearYouCard extends StatelessWidget {
  const _NearYouCard({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Ink(
          padding: EdgeInsets.all(r.rw(14)),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.promoGreenBg,
                const Color(0xFFD1FAE5),
              ],
            ),
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(
              color: AppColors.promoGreen.withValues(alpha: 0.25),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.promoGreen.withValues(alpha: 0.12),
                blurRadius: r.rw(12),
                offset: Offset(0, r.rh(4)),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                right: r.rw(-8),
                bottom: r.rh(-8),
                child: Icon(
                  LucideIcons.mapPinned,
                  size: r.sp(52),
                  color: AppColors.promoGreen.withValues(alpha: 0.12),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Near You',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(15),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  VGapPx(4),
                  Text(
                    '24 stores within 1 km',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    'Groceries, food & more',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(10),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
                  VGapPx(12),
                  _PromoCta(
                    label: 'Explore Now',
                    color: AppColors.promoGreen,
                    onTap: onTap,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoBeyondCard extends StatelessWidget {
  const _GoBeyondCard({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Ink(
          padding: EdgeInsets.all(r.rw(14)),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.homeNavy,
                const Color(0xFF2D3568),
              ],
            ),
            borderRadius: BorderRadius.circular(r.radiusLg),
            boxShadow: [
              BoxShadow(
                color: AppColors.homeNavy.withValues(alpha: 0.3),
                blurRadius: r.rw(14),
                offset: Offset(0, r.rh(5)),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                right: r.rw(-6),
                bottom: r.rh(-6),
                child: Icon(
                  LucideIcons.globe,
                  size: r.sp(52),
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(8),
                      vertical: r.rh(3),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brandOrange.withValues(alpha: 0.9),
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
                          ),
                        ),
                        HGapPx(3),
                        Icon(
                          LucideIcons.sparkles,
                          size: r.sp(9),
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                  VGapPx(8),
                  Text(
                    'Go Beyond',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(15),
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  VGapPx(4),
                  Text(
                    'Compare sellers globally',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                  VGapPx(12),
                  _PromoCta(
                    label: 'Explore Pro',
                    color: AppColors.brandOrange,
                    light: true,
                    onTap: onTap,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromoCta extends StatelessWidget {
  const _PromoCta({
    required this.label,
    required this.color,
    this.light = false,
    this.onTap,
  });

  final String label;
  final Color color;
  final bool light;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(12),
            vertical: r.rh(7),
          ),
          decoration: BoxDecoration(
            color: light ? color : color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(r.radiusMd),
            border: light
                ? null
                : Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w700,
                    color: light ? Colors.white : color,
                  ),
                ),
              ),
              HGapPx(4),
              Icon(
                LucideIcons.arrowRight,
                size: r.sp(12),
                color: light ? Colors.white : color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
