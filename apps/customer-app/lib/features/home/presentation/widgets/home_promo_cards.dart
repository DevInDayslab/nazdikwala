import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../discovery/application/discovery_provider.dart';
import 'home_card_image.dart';

/// "Near You" and "Go Beyond Nearby": wide cards in a swipeable row, the next
/// one peeking in.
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

  static const _cardHeight = 132.0;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final count = nearYouStoreCount;
    final radiusKm = kListRadiusMeters ~/ 1000;
    // Discovery returns at most 100 shops, so 100 means "at least 100".
    final countLabel = count != null && count >= 100 ? '100+' : '$count';
    final nearYouTitle = count != null && count > 0
        ? '$countLabel local ${count == 1 ? 'shop' : 'shops'} near you'
        : 'Local shops near you';

    // Full width when it is the only card.
    final width = onGoBeyondTap == null
        ? MediaQuery.sizeOf(context).width - r.homePadding.horizontal
        : (MediaQuery.sizeOf(context).width - r.homePadding.left) * 0.84;

    return SizedBox(
      height: MediaQuery.textScalerOf(context).scale(r.rw(_cardHeight)),
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: r.homePadding,
        children: [
          SizedBox(
            width: width,
            child: _PromoCard(
              key: const Key('home-promo-near-you'),
              badgeLabel: 'Near You',
              title: nearYouCountLoading ? 'Finding stores…' : nearYouTitle,
              subtitle: 'Your favourites, within $radiusKm\u00a0km',
              ctaLabel: 'Explore shops',
              colors: const [Color(0xFF1E3A8A), Color(0xFF2563EB)],
              illustrationAsset: 'assets/images/home/hero/near_you.png',
              bleedArt: true,
              onTap: onNearYouTap,
            ),
          ),
          if (onGoBeyondTap != null) HGapPx(12),
          if (onGoBeyondTap != null)
            SizedBox(
              width: width,
              child: _PromoCard(
                key: const Key('home-promo-go-beyond'),
                badgeLabel: 'PREMIUM',
                badgeIcon: LucideIcons.lock,
                title: 'Go Beyond Nearby',
                subtitle: 'Compare sellers and prices',
                ctaLabel: 'Explore Premium',
                colors: const [Color(0xFF12184A), Color(0xFF3B1F7A)],
                illustrationAsset: 'assets/images/home/hero/premium.png',
                onTap: onGoBeyondTap,
              ),
            ),
        ],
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
    required this.colors,
    this.bleedArt = false,
    this.badgeIcon,
    this.onTap,
  });

  final String badgeLabel;
  final IconData? badgeIcon;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String illustrationAsset;
  final bool bleedArt;
  final List<Color> colors;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final artSize = r.rw(104);
    // A bled picture is bigger but runs off the edge, so the words keep their
    // room.
    final paintSize = bleedArt ? r.rw(132) : artSize;
    const gold = Color(0xFFFFE08A);

    return Material(
      borderRadius: BorderRadius.circular(r.rw(20)),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: -r.rw(18),
                top: -r.rw(18),
                child: CircleAvatar(
                  radius: r.rw(70),
                  backgroundColor: Colors.white.withValues(alpha: 0.10),
                ),
              ),
              Positioned(
                right: bleedArt ? -r.rw(22) : r.rw(12),
                bottom: bleedArt ? 0 : r.rw(14),
                child: Image.asset(
                  illustrationAsset,
                  width: paintSize,
                  height: paintSize,
                  fit: BoxFit.contain,
                  cacheWidth: cachePx(
                    paintSize,
                    MediaQuery.devicePixelRatioOf(context),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(16),
                  r.rw(12),
                  artSize + r.rw(16),
                  r.rw(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          badgeLabel.toUpperCase(),
                          style: AppText.caption(context, color: gold).copyWith(
                            fontSize: r.sp(10),
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                        if (badgeIcon != null) ...[
                          HGapPx(4),
                          Icon(badgeIcon, size: r.sp(11), color: gold),
                        ],
                      ],
                    ),
                    VGapPx(2),
                    // Shrinks on a narrow phone instead of cutting the words.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        title,
                        style: AppText.headline(context, color: Colors.white),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        subtitle,
                        style: AppText.caption(context, color: Colors.white70),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.rw(14),
                        vertical: r.rw(6),
                      ),
                      decoration: const ShapeDecoration(
                        color: Colors.white,
                        shape: StadiumBorder(),
                      ),
                      child: Text(
                        ctaLabel,
                        style: AppText.label(context, color: AppColors.navy),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
