import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../products/presentation/widgets/product_tile.dart';
import '../../data/search_models.dart';

/// Client-side refinements for the explore feed. Each one only uses data the
/// tiles already carry, so nothing pretends to filter what it cannot.
enum ExploreFilter { openNow, underOneKm, topRated, offers, lateNight }

extension ExploreFilterX on ExploreFilter {
  String get label => switch (this) {
    ExploreFilter.openNow => 'Open Now',
    ExploreFilter.underOneKm => 'Under 1 km',
    ExploreFilter.topRated => 'Top Rated',
    ExploreFilter.offers => 'Offers',
    ExploreFilter.lateNight => 'Late Night',
  };

  IconData get icon => switch (this) {
    ExploreFilter.openNow => Icons.circle,
    ExploreFilter.underOneKm => LucideIcons.mapPin,
    ExploreFilter.topRated => Icons.star_rounded,
    ExploreFilter.offers => LucideIcons.badgePercent,
    ExploreFilter.lateNight => Icons.nightlight_round,
  };

  Color get iconColor => switch (this) {
    ExploreFilter.openNow => AppColors.success,
    ExploreFilter.underOneKm => AppColors.navy,
    ExploreFilter.topRated => const Color(0xFFF59E0B),
    ExploreFilter.offers => AppColors.brandOrange,
    ExploreFilter.lateNight => AppColors.navy,
  };

  bool matches(ExploreTile tile) => switch (this) {
    ExploreFilter.openNow => tile.isOpen == true,
    ExploreFilter.underOneKm => _withinOneKm(tile.distance),
    ExploreFilter.topRated => (tile.rating ?? 0) >= 4,
    ExploreFilter.offers => tile.offer != null && tile.offer!.isNotEmpty,
    ExploreFilter.lateNight => tile.isLateNight,
  };
}

bool _withinOneKm(String? distance) {
  if (distance == null) return false;
  final value = distance.trim().toLowerCase();
  final number = double.tryParse(
    RegExp(r'[\d.]+').firstMatch(value)?.group(0) ?? '',
  );
  if (number == null) return false;
  if (value.contains('km')) return number <= 1;
  return value.contains('m');
}

class ExploreFilterPills extends StatelessWidget {
  const ExploreFilterPills({
    super.key,
    required this.selected,
    required this.onToggle,
  });

  final Set<ExploreFilter> selected;
  final ValueChanged<ExploreFilter> onToggle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      height: r.rh(32),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
        itemCount: ExploreFilter.values.length,
        separatorBuilder: (_, _) => HGapPx(8),
        itemBuilder: (context, index) {
          final filter = ExploreFilter.values[index];
          final active = selected.contains(filter);
          return GestureDetector(
            onTap: () => onToggle(filter),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: EdgeInsets.symmetric(horizontal: r.rw(11)),
              decoration: BoxDecoration(
                color: active ? AppColors.navy : AppColors.surface,
                borderRadius: BorderRadius.circular(r.rw(20)),
                border: Border.all(
                  color: active ? AppColors.navy : AppColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    filter.icon,
                    size: r.sp(filter == ExploreFilter.openNow ? 8 : 13),
                    color: active ? Colors.white : filter.iconColor,
                  ),
                  HGapPx(5),
                  Text(
                    filter.label,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(11.5),
                      fontWeight: FontWeight.w600,
                      color: active ? Colors.white : AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class ExploreSectionHeader extends StatelessWidget {
  const ExploreSectionHeader({super.key, required this.title, this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              semanticsLabel: title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.label(context, color: AppColors.textSecondary)
                  .copyWith(
                    fontSize: r.sp(12.5),
                    fontWeight: FontWeight.w600,
                    letterSpacing: r.sp(1.4),
                  ),
            ),
          ),
          if (onSeeAll != null)
            GestureDetector(
              onTap: onSeeAll,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: r.rh(6)),
                child: Row(
                  children: [
                    Text(
                      'See all',
                      style: AppText.label(
                        context,
                        color: AppColors.brandOrange,
                      ),
                    ),
                    HGapPx(4),
                    Icon(
                      LucideIcons.arrowRight,
                      size: r.sp(16),
                      color: AppColors.brandOrange,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ExploreNewNearbyRow extends StatelessWidget {
  const ExploreNewNearbyRow({super.key, required this.shops, this.onTap});

  final List<ExploreTile> shops;
  final ValueChanged<ExploreTile>? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(66);

    return SizedBox(
      height: size + r.sp(13) * 1.25 * 2 + r.rh(12),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
        itemCount: shops.length,
        separatorBuilder: (_, _) => HGapPx(14),
        itemBuilder: (context, index) {
          final tile = shops[index];
          return GestureDetector(
            onTap: () => onTap?.call(tile),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: size + r.rw(8),
              child: Column(
                children: [
                  Container(
                    padding: EdgeInsets.all(r.rw(2)),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.navySoft,
                    ),
                    child: ClipOval(
                      child: HomeCardImage(
                        width: size - r.rw(4),
                        height: size - r.rw(4),
                        imageColor: tile.imageColor,
                        placeholderIcon: tile.placeholderIcon,
                        imageUrl: tile.imageUrl,
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                  ),
                  VGapPx(8),
                  Text(
                    tile.headerTitle,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption(context, color: AppColors.navy),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.isFavorite, required this.onTap});

  final bool isFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Semantics(
      button: true,
      label: isFavorite ? 'Remove from favourites' : 'Add to favourites',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: r.rw(26),
          height: r.rw(26),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.16),
                blurRadius: r.rw(8),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              LucideIcons.heart,
              key: ValueKey(isFavorite),
              size: r.sp(13),
              fill: isFavorite ? 1 : 0,
              color: isFavorite ? AppColors.error : AppColors.navy,
            ),
          ),
        ),
      ),
    );
  }
}

/// Picture-first card for shops, restaurants and services: offer on the
/// picture, rating on its lower edge, then the name and one line of detail.
/// Three fit across a phone.
class ExploreShopCard extends StatelessWidget {
  const ExploreShopCard({
    super.key,
    required this.tile,
    required this.width,
    this.onTap,
    this.isFavorite = false,
    this.onFavoriteTap,
  });

  final ExploreTile tile;
  final double width;
  final VoidCallback? onTap;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;

  static double _pictureHeight(double width) => width * 0.82;

  static double height(BuildContext context, double width) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    double line(double size) => scaler.scale(r.sp(size)) * 1.3;
    return _pictureHeight(width) +
        r.rw(10) +
        r.rw(6) +
        line(13) * 2 +
        line(11.5) +
        4;
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final picture = _pictureHeight(width);
    final radius = BorderRadius.circular(r.rw(14));
    final label = tile.isSponsored ? 'Ad' : tile.offer;
    final detail = [
      if (tile.distance != null && tile.distance!.isNotEmpty) tile.distance!,
      if (tile.isOpen != null) tile.isOpen! ? 'Open' : 'Closed',
    ].join(' • ');

    return SizedBox(
      width: width,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: width,
              height: picture + r.rw(10),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: radius,
                    child: HomeCardImage(
                      width: width,
                      height: picture,
                      imageColor: tile.imageColor,
                      placeholderIcon: tile.placeholderIcon,
                      imageUrl: tile.imageUrl,
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  if (label != null && label.isNotEmpty)
                    Positioned(
                      left: 0,
                      top: r.rw(8),
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth:
                              width - r.rw(onFavoriteTap == null ? 8 : 34),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: r.rw(6),
                          vertical: r.rw(3),
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.navy.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.horizontal(
                            right: Radius.circular(r.rw(6)),
                          ),
                        ),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption(context, color: Colors.white)
                              .copyWith(
                                fontSize: r.sp(10),
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ),
                  if (onFavoriteTap != null)
                    Positioned(
                      right: r.rw(5),
                      top: r.rw(5),
                      child: _FavoriteButton(
                        isFavorite: isFavorite,
                        onTap: onFavoriteTap!,
                      ),
                    ),
                  if ((tile.rating ?? 0) > 0)
                    Positioned(
                      left: r.rw(6),
                      bottom: 0,
                      child: _RatingPill(rating: tile.rating!),
                    ),
                ],
              ),
            ),
            SizedBox(height: r.rw(6)),
            Text(
              tile.headerTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.label(context, color: AppColors.navy),
            ),
            if (detail.isNotEmpty)
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption(context).copyWith(fontSize: r.sp(11.5)),
              ),
          ],
        ),
      ),
    );
  }
}

/// White-rimmed green "4.3 ★" that sits on the picture's lower edge.
class _RatingPill extends StatelessWidget {
  const _RatingPill({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(6), vertical: r.rw(2)),
      decoration: BoxDecoration(
        color: AppColors.success,
        borderRadius: BorderRadius.circular(r.rw(20)),
        border: Border.all(color: AppColors.surface, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            rating.toStringAsFixed(1),
            textScaler: TextScaler.noScaling,
            style: AppText.caption(
              context,
              color: Colors.white,
            ).copyWith(fontSize: r.sp(11), fontWeight: FontWeight.w800),
          ),
          HGapPx(2),
          Icon(Icons.star_rounded, size: r.sp(11), color: Colors.white),
        ],
      ),
    );
  }
}

class ExploreAdBadge extends StatelessWidget {
  const ExploreAdBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(6), vertical: r.rw(2)),
      decoration: BoxDecoration(
        color: AppColors.navy.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(r.rw(6)),
      ),
      child: Text(
        'Ad',
        style: AppText.caption(
          context,
          color: Colors.white,
        ).copyWith(fontSize: r.sp(10), fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Draws one product at the given width, with its cart control.
typedef ExploreProductBuilder =
    Widget Function(BuildContext context, ExploreTile tile, double width);

/// The app's shared product tile, without a cart control. The Explore screen
/// passes its own builder to add one.
Widget exploreProductTile(
  BuildContext context,
  ExploreTile tile,
  double width, {
  VoidCallback? onTap,
}) {
  return ProductTile(
    tileWidth: width,
    name: tile.title,
    price: tile.price ?? '',
    originalPrice: tile.originalPrice,
    offer: tile.price == null ? null : tile.offer,
    rating: tile.rating ?? 0,
    imageColor: tile.imageColor,
    placeholderIcon: tile.placeholderIcon,
    imageUrl: tile.imageUrl,
    showAdd: false,
    imageBadge: tile.isSponsored ? const ExploreAdBadge() : null,
    onTap: onTap ?? () {},
  );
}

/// Height every card in a set needs; products and shops are never mixed.
double _cardHeight(
  BuildContext context,
  List<ExploreTile> tiles,
  double width,
) {
  if (tiles.first.kind != ExploreTileKind.product) {
    return ExploreShopCard.height(context, width);
  }
  return ProductTile.height(
    context,
    rating: tiles.any((t) => (t.rating ?? 0) > 0),
    tileWidth: width,
  );
}

/// How one card is drawn inside a rail or grid.
typedef ExploreCardBuilder =
    Widget Function(BuildContext context, ExploreTile tile, double width);

/// Horizontally scrolling row of cards.
class ExploreRail extends StatelessWidget {
  const ExploreRail({super.key, required this.tiles, required this.card});

  final List<ExploreTile> tiles;
  final ExploreCardBuilder card;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final width = r.rw(112);

    return SizedBox(
      height: _cardHeight(context, tiles, width),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
        itemCount: tiles.length,
        separatorBuilder: (_, _) => HGapPx(10),
        itemBuilder: (context, index) => card(context, tiles[index], width),
      ),
    );
  }
}

/// Three-across grid of cards.
class ExploreCardGrid extends StatelessWidget {
  const ExploreCardGrid({super.key, required this.tiles, required this.card});

  final List<ExploreTile> tiles;
  final ExploreCardBuilder card;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final gap = r.rw(10);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
      child: LayoutBuilder(
        builder: (context, c) {
          // Rounded down so floating point never wraps the third card.
          final width = ((c.maxWidth - gap * 2) / 3).floorToDouble();
          final height = _cardHeight(context, tiles, width);
          return Wrap(
            spacing: gap,
            runSpacing: r.rw(12),
            children: [
              for (final tile in tiles)
                SizedBox(
                  width: width,
                  height: height,
                  child: card(context, tile, width),
                ),
            ],
          );
        },
      ),
    );
  }
}
