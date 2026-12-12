import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../discovery/application/discovery_provider.dart';
import 'home_card_image.dart';
import 'home_category_row.dart';

/// "Near You" and "Go Beyond Nearby" side-by-side cards: a small coloured
/// label, the offer, a text link, and art in the lower right.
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

  static const _cardHeight = 112.0;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final count = nearYouStoreCount;
    final radiusKm = kHomeDiscoveryRadiusMeters ~/ 1000;
    final nearYouTitle = count != null && count > 0
        ? '$count ${count == 1 ? 'store' : 'stores'} within $radiusKm\u00a0km'
        : 'Stores within $radiusKm\u00a0km';

    return Padding(
      padding: r.homePadding,
      child: SizedBox(
        height: MediaQuery.textScalerOf(context).scale(r.rw(_cardHeight)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _PromoCard(
                key: const Key('home-promo-near-you'),
                badgeLabel: 'Near You',
                title: nearYouCountLoading ? 'Finding stores…' : nearYouTitle,
                ctaLabel: 'Explore',
                accent: const Color(0xFF1D4ED8),
                background: const Color(0xFFEAF2FF),
                illustrationAsset: HomeCategoryAssets.shop,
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
                ctaLabel: 'Go Pro',
                accent: const Color(0xFF6D28D9),
                background: const Color(0xFFF3EDFF),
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
    required this.ctaLabel,
    required this.illustrationAsset,
    required this.accent,
    required this.background,
    this.badgeIcon,
    this.onTap,
  });

  final String badgeLabel;
  final IconData? badgeIcon;
  final String title;
  final String ctaLabel;
  final String illustrationAsset;
  final Color accent;
  final Color background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final artSize = r.rw(52);

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(r.rw(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              right: r.rw(8),
              bottom: r.rw(8),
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
            Padding(
              padding: EdgeInsets.all(r.rw(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        badgeLabel.toUpperCase(),
                        style: AppText.caption(context, color: accent).copyWith(
                          fontSize: r.sp(10),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      if (badgeIcon != null) ...[
                        HGapPx(4),
                        Icon(badgeIcon, size: r.sp(11), color: accent),
                      ],
                    ],
                  ),
                  VGapPx(4),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title(
                      context,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ctaLabel,
                        style: AppText.label(context, color: accent),
                      ),
                      HGapPx(3),
                      Icon(
                        LucideIcons.arrowRight,
                        size: r.sp(14),
                        color: accent,
                      ),
                    ],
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
