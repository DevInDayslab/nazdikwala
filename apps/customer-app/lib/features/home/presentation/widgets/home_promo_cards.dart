import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import 'home_card_image.dart';
import '../../../discovery/application/discovery_provider.dart';

class HomePromoCards extends StatelessWidget {
  const HomePromoCards({
    super.key,
    this.onNearYouTap,
    this.onGoBeyondTap,
    this.nearYouStoreCount,
    this.nearYouCountLoading = false,
  });

  final VoidCallback? onNearYouTap;
  final VoidCallback? onGoBeyondTap;
  final int? nearYouStoreCount;
  final bool nearYouCountLoading;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.homePadding.copyWith(top: 0, bottom: 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _PromoModeCard(
                background: AppColors.promoNearYouBg,
                accent: AppColors.promoNearYou,
                badgeLabel: 'NEAR YOU',
                title: 'Near You',
                illustrationAsset:
                    'assets/images/home/near_you_illustration.png',
                onTap: onNearYouTap,
                subtitle: [
                  if (nearYouCountLoading) ...[
                    SizedBox(
                      width: r.sp(12),
                      height: r.sp(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: AppColors.promoNearYou,
                      ),
                    ),
                    VGapPx(4),
                  ] else if (nearYouStoreCount != null &&
                      nearYouStoreCount! > 0) ...[
                    Text(
                      '$nearYouStoreCount ${nearYouStoreCount == 1 ? 'store' : 'stores'} within ${kHomeDiscoveryRadiusMeters ~/ 1000} km',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w600,
                        color: AppColors.promoNearYou,
                        height: 1.3,
                      ),
                    ),
                    VGapPx(4),
                  ],
                  Text(
                    'Groceries • Food • Services',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(10),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
                ctaLabel: 'Explore',
              ),
            ),
            HGapPx(10),
            Expanded(
              child: _PromoModeCard(
                background: AppColors.promoProBg,
                accent: AppColors.promoPro,
                badgeLabel: 'PRO',
                badgeIcon: LucideIcons.lock,
                title: 'Go Beyond Nearby',
                illustrationAsset:
                    'assets/images/home/go_beyond_illustration.png',
                onTap: onGoBeyondTap,
                subtitle: [
                  Text(
                    'Compare sellers & get best prices worldwide',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
                ctaLabel: 'Explore Pro',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromoModeCard extends StatelessWidget {
  const _PromoModeCard({
    required this.background,
    required this.accent,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.illustrationAsset,
    this.badgeIcon,
    this.onTap,
  });

  final Color background;
  final Color accent;
  final String badgeLabel;
  final IconData? badgeIcon;
  final String title;
  final List<Widget> subtitle;
  final String ctaLabel;
  final String illustrationAsset;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(18)),
        child: Ink(
          padding: EdgeInsets.fromLTRB(
            r.rw(12),
            r.rh(12),
            r.rw(12),
            r.rh(12),
          ),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(r.rw(18)),
            border: Border.all(
              color: accent.withValues(alpha: 0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: r.rw(14),
                offset: Offset(0, r.rh(4)),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PromoBadge(
                    label: badgeLabel,
                    color: accent,
                    icon: badgeIcon,
                  ),
                  VGapPx(8),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(15),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      height: 1.2,
                      letterSpacing: -0.2,
                    ),
                  ),
                  VGapPx(4),
                  ...subtitle,
                  VGapPx(8),
                  Center(
                    child: SizedBox(
                      width: r.rw(88),
                      height: r.rh(80),
                      child: Image.asset(
                        illustrationAsset,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        cacheWidth: cachePx(
                          r.rw(88),
                          View.of(context).devicePixelRatio,
                        ),
                        cacheHeight: cachePx(
                          r.rh(80),
                          View.of(context).devicePixelRatio,
                        ),
                      ),
                    ),
                  ),
                  VGapPx(10),
                ],
              ),
              _PromoCta(
                label: ctaLabel,
                color: accent,
                onTap: onTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromoBadge extends StatelessWidget {
  const _PromoBadge({
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(10),
        vertical: r.rh(4),
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(r.radiusXl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(9),
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.6,
              height: 1,
            ),
          ),
          if (icon != null) ...[
            HGapPx(4),
            Icon(icon, size: r.sp(10), color: Colors.white),
          ],
        ],
      ),
    );
  }
}

class _PromoCta extends StatelessWidget {
  const _PromoCta({
    required this.label,
    required this.color,
    this.onTap,
  });

  final String label;
  final Color color;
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
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(8),
            vertical: r.rh(8),
          ),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(r.radiusXl),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.28),
                blurRadius: r.rw(8),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              HGapPx(4),
              Icon(
                LucideIcons.arrowRight,
                size: r.sp(12),
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
