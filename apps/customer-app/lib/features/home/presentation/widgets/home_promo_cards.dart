import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../discovery/application/discovery_provider.dart';
import 'home_card_image.dart';
import 'home_category_row.dart';

/// "Near You" and "Go Beyond Nearby" side-by-side cards: copy on the left,
/// a 3D illustration on the right, navy pill CTA.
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

  static const _cardHeight = 150.0;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final count = nearYouStoreCount;
    final radiusKm = kHomeDiscoveryRadiusMeters ~/ 1000;
    final nearYouTitle = count != null && count > 0
        ? '$count ${count == 1 ? 'store' : 'stores'} within $radiusKm km'
        : 'Stores within $radiusKm km';

    return Padding(
      padding: r.homePadding,
      child: SizedBox(
        height: r.rw(_cardHeight),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _PromoCard(
                key: const Key('home-promo-near-you'),
                badgeLabel: 'Near You',
                title: nearYouCountLoading ? 'Finding stores…' : nearYouTitle,
                subtitle: 'Groceries • Food • Services',
                ctaLabel: 'Explore Now',
                illustrationAsset:
                    'assets/images/home/near_you_illustration.png',
                onTap: onNearYouTap,
              ),
            ),
            HGapPx(10),
            Expanded(
              child: _PromoCard(
                key: const Key('home-promo-go-beyond'),
                badgeLabel: 'PRO',
                badgeIcon: LucideIcons.lock,
                title: 'Go Beyond Nearby',
                subtitle: 'Compare sellers & get best prices',
                ctaLabel: 'Explore Pro',
                illustrationAsset: HomeCategoryAssets.globalSearch,
                onTap: onGoBeyondTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({
    super.key,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.illustrationAsset,
    this.badgeIcon,
    this.onTap,
  });

  final String badgeLabel;
  final IconData? badgeIcon;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String illustrationAsset;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(18));
    final artSize = r.rw(70);

    return Material(
      color: AppColors.promoNearYouBg,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              right: r.rw(4),
              top: 0,
              bottom: 0,
              child: Center(
                child: Image.asset(
                  illustrationAsset,
                  width: artSize,
                  height: artSize,
                  fit: BoxFit.contain,
                  cacheWidth: cachePx(
                    artSize,
                    MediaQuery.devicePixelRatioOf(context),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(r.rw(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Pill(
                    label: badgeLabel,
                    icon: badgeIcon,
                    fontSize: r.sp(10),
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(9),
                      vertical: r.rw(3),
                    ),
                  ),
                  VGapPx(6),
                  Padding(
                    padding: EdgeInsets.only(right: artSize - r.rw(18)),
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                        height: 1.15,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  VGapPx(4),
                  Padding(
                    padding: EdgeInsets.only(right: artSize - r.rw(18)),
                    child: Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(10),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const Spacer(),
                  _Pill(
                    label: ctaLabel,
                    trailing: LucideIcons.arrowRight,
                    fontSize: r.sp(11),
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(12),
                      vertical: r.rw(7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.fontSize,
    required this.padding,
    this.icon,
    this.trailing,
  });

  final String label;
  final double fontSize;
  final EdgeInsets padding;
  final IconData? icon;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    final iconSize = fontSize + 1;
    return Container(
      padding: padding,
      decoration: const ShapeDecoration(
        color: AppColors.navy,
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.figtree(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1.1,
              ),
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 4),
            Icon(icon, size: iconSize, color: Colors.white),
          ],
          if (trailing != null) ...[
            const SizedBox(width: 4),
            Icon(trailing, size: iconSize, color: Colors.white),
          ],
        ],
      ),
    );
  }
}
