import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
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
      height: r.rh(40),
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
              padding: EdgeInsets.symmetric(horizontal: r.rw(14)),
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
                    size: r.sp(filter == ExploreFilter.openNow ? 9 : 15),
                    color: active ? Colors.white : filter.iconColor,
                  ),
                  HGapPx(6),
                  Text(
                    filter.label,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(13),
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
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.figtree(
                fontSize: r.sp(20),
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
                letterSpacing: -0.3,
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
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w600,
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
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                      height: 1.25,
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

String _compactCount(int count) {
  if (count >= 1000) {
    final k = count / 1000;
    return '${k >= 10 ? k.round() : k.toStringAsFixed(1)}k';
  }
  return '$count';
}

/// Star, score and (optionally) the number of ratings: "★ 4.5 (12k)".
class _RatingLabel extends StatelessWidget {
  const _RatingLabel({required this.rating, this.count, this.size = 13});

  final double rating;
  final int? count;
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.star_rounded,
          size: r.sp(size + 3),
          color: const Color(0xFFF59E0B),
        ),
        HGapPx(3),
        Text(
          rating.toStringAsFixed(1),
          style: GoogleFonts.figtree(
            fontSize: r.sp(size),
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        if (count != null && count! > 0) ...[
          HGapPx(3),
          Text(
            '(${_compactCount(count!)})',
            style: GoogleFonts.figtree(
              fontSize: r.sp(size - 1),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _OpenStatus extends StatelessWidget {
  const _OpenStatus({required this.isOpen});

  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = isOpen ? AppColors.success : AppColors.error;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: r.rw(8),
          height: r.rw(8),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        HGapPx(5),
        Flexible(
          child: Text(
            isOpen ? 'Open now' : 'Closed',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _ImageBadge extends StatelessWidget {
  const _ImageBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      constraints: BoxConstraints(maxWidth: r.rw(200)),
      padding: EdgeInsets.symmetric(horizontal: r.rw(10), vertical: r.rh(4)),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(r.rw(14)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.figtree(
          fontSize: r.sp(11),
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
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
          width: r.rw(36),
          height: r.rw(36),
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
              size: r.sp(17),
              fill: isFavorite ? 1 : 0,
              color: isFavorite ? AppColors.error : AppColors.navy,
            ),
          ),
        ),
      ),
    );
  }
}

/// Featured shop: large cover with offer and favourite, then avatar, name,
/// category and distance, rating and open status, and a navy CTA.
class ExploreShopCard extends StatelessWidget {
  const ExploreShopCard({
    super.key,
    required this.tile,
    this.onTap,
    this.isFavorite = false,
    this.onFavoriteTap,
  });

  final ExploreTile tile;
  final VoidCallback? onTap;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusXl);
    final category =
        tile.category ??
        (tile.subtitle != tile.offer && tile.subtitle != tile.distance
            ? tile.subtitle
            : null);
    final meta = [
      if (tile.isSponsored) 'Ad',
      if (category != null && category.isNotEmpty) category,
      if (tile.distance != null && tile.distance!.isNotEmpty) tile.distance!,
    ].join(' • ');
    final offer = tile.offer;
    final hasRating = (tile.rating ?? 0) > 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        r.screenPadding.left,
        0,
        r.screenPadding.right,
        r.rh(16),
      ),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: radius,
            border: Border.all(color: AppColors.navySoft),
            boxShadow: [
              BoxShadow(
                color: AppColors.cardShadow,
                blurRadius: r.rw(20),
                offset: Offset(0, r.rh(6)),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, c) => Stack(
                    children: [
                      HomeCardImage(
                        width: c.maxWidth,
                        height: r.rh(150),
                        imageColor: tile.imageColor,
                        placeholderIcon: tile.placeholderIcon,
                        imageUrl: tile.imageUrl,
                        borderRadius: BorderRadius.zero,
                      ),
                      if (offer != null && offer.isNotEmpty)
                        Positioned(
                          left: r.rw(12),
                          top: r.rh(12),
                          child: _ImageBadge(
                            label: offer,
                            color: AppColors.brandOrange,
                          ),
                        ),
                      if (onFavoriteTap != null)
                        Positioned(
                          right: r.rw(10),
                          top: r.rh(10),
                          child: _FavoriteButton(
                            isFavorite: isFavorite,
                            onTap: onFavoriteTap!,
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.rw(12),
                    r.rh(12),
                    r.rw(12),
                    r.rh(14),
                  ),
                  child: Row(
                    children: [
                      ClipOval(
                        child: HomeCardImage(
                          width: r.rw(48),
                          height: r.rw(48),
                          imageColor: tile.imageColor,
                          placeholderIcon: tile.placeholderIcon,
                          imageUrl: tile.imageUrl,
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                      HGapPx(10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tile.headerTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(16),
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                                height: 1.2,
                              ),
                            ),
                            if (meta.isNotEmpty) ...[
                              VGapPx(2),
                              Text(
                                meta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(12),
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                            if (hasRating || tile.isOpen != null) ...[
                              VGapPx(5),
                              Row(
                                children: [
                                  if (hasRating)
                                    _RatingLabel(
                                      rating: tile.rating!,
                                      count: tile.reviewCount,
                                    ),
                                  if (hasRating && tile.isOpen != null)
                                    Container(
                                      width: 1,
                                      height: r.rh(14),
                                      margin: EdgeInsets.symmetric(
                                        horizontal: r.rw(8),
                                      ),
                                      color: AppColors.border,
                                    ),
                                  if (tile.isOpen != null)
                                    Flexible(
                                      child: _OpenStatus(isOpen: tile.isOpen!),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      HGapPx(8),
                      _NavyPillButton(label: tile.ctaText, onTap: onTap),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavyPillButton extends StatelessWidget {
  const _NavyPillButton({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Material(
      color: AppColors.navy,
      borderRadius: BorderRadius.circular(r.rw(22)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(22)),
        child: Padding(
          padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(9), r.rw(10), r.rh(9)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              HGapPx(4),
              Icon(
                LucideIcons.chevronRight,
                size: r.sp(16),
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ExploreProductRail extends StatelessWidget {
  const ExploreProductRail({super.key, required this.products, this.onTap});

  final List<ExploreTile> products;
  final ValueChanged<ExploreTile>? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    final line = scaler.scale(r.sp(13)) * 1.4;
    final button = scaler.scale(r.sp(12)) * 1.25 + r.rh(10) + 2.4;

    return SizedBox(
      height: r.rh(88) + line * 4 + button + r.rh(16) + r.rh(9) + r.rh(20),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(
          r.screenPadding.left,
          r.rh(2),
          r.screenPadding.right,
          r.rh(10),
        ),
        itemCount: products.length,
        separatorBuilder: (_, _) => HGapPx(10),
        itemBuilder: (context, index) {
          final tile = products[index];
          return ExploreProductCard(
            key: Key(
              tile.kind == ExploreTileKind.product
                  ? 'explore-tile-${tile.id}'
                  : 'explore-rail-$index-${tile.id}',
            ),
            tile: tile,
            onTap: () => onTap?.call(tile),
          );
        },
      ),
    );
  }
}

/// Compact rail card: products show rating, price and MRP; shops fall back
/// to distance, open status and their offer.
class ExploreProductCard extends StatelessWidget {
  const ExploreProductCard({
    super.key,
    required this.tile,
    this.onTap,
    this.width,
  });

  final ExploreTile tile;
  final VoidCallback? onTap;

  /// Defaults to the rail width; the grid passes its column width.
  final double? width;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final width = this.width ?? r.rw(118);
    final radius = BorderRadius.circular(r.radiusLg);
    final isProduct = tile.kind == ExploreTileKind.product;
    final price = tile.price ?? (isProduct ? tile.offer : null);
    final badge = isProduct && tile.price != null ? tile.offer : null;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: radius,
          border: Border.all(color: AppColors.navySoft),
          boxShadow: [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: r.rw(12),
              offset: Offset(0, r.rh(4)),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  HomeCardImage(
                    width: width,
                    height: r.rh(88),
                    imageColor: tile.imageColor,
                    placeholderIcon: tile.placeholderIcon,
                    imageUrl: tile.imageUrl,
                    borderRadius: BorderRadius.zero,
                  ),
                  if (tile.isSponsored || badge != null)
                    Positioned(
                      left: r.rw(6),
                      top: r.rh(6),
                      child: _ImageBadge(
                        label: tile.isSponsored ? 'Ad' : badge!,
                        color: tile.isSponsored
                            ? AppColors.navy.withValues(alpha: 0.85)
                            : AppColors.brandOrange,
                      ),
                    ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.rw(8),
                    r.rh(8),
                    r.rw(8),
                    r.rh(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tile.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy,
                          height: 1.25,
                        ),
                      ),
                      if ((tile.rating ?? 0) > 0) ...[
                        VGapPx(3),
                        _RatingLabel(
                          rating: tile.rating!,
                          count: tile.reviewCount,
                          size: 12,
                        ),
                      ],
                      if (!isProduct && tile.distance != null) ...[
                        VGapPx(3),
                        Text(
                          [
                            tile.distance!,
                            if (tile.isOpen != null)
                              tile.isOpen! ? 'Open' : 'Closed',
                          ].join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      if (price != null) ...[
                        VGapPx(3),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Flexible(
                              child: Text(
                                price,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(16),
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                            if (tile.originalPrice != null &&
                                tile.originalPrice != price) ...[
                              HGapPx(4),
                              Flexible(
                                child: Text(
                                  tile.originalPrice!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.figtree(
                                    fontSize: r.sp(11),
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ] else if (!isProduct && tile.offer != null) ...[
                        VGapPx(3),
                        Text(
                          tile.offer!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandOrange,
                          ),
                        ),
                      ],
                      const Spacer(),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(vertical: r.rh(5)),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(r.rw(18)),
                          border: Border.all(color: AppColors.navy, width: 1.2),
                        ),
                        child: Text(
                          tile.ctaText,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two-column product grid for the Products tab.
class ExploreProductGrid extends StatelessWidget {
  const ExploreProductGrid({super.key, required this.products, this.onTap});

  final List<ExploreTile> products;
  final ValueChanged<ExploreTile>? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    final line = scaler.scale(r.sp(13)) * 1.4;
    final button = scaler.scale(r.sp(12)) * 1.25 + r.rh(10) + 2.4;
    final cardHeight = r.rh(88) + line * 3 + button + r.rh(16) + r.rh(17);
    final gap = r.rw(12);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
      child: LayoutBuilder(
        builder: (context, c) {
          final width = (c.maxWidth - gap) / 2;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final tile in products)
                SizedBox(
                  width: width,
                  height: cardHeight,
                  child: ExploreProductCard(
                    key: Key('explore-grid-${tile.id}'),
                    tile: tile,
                    width: width,
                    onTap: () => onTap?.call(tile),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
