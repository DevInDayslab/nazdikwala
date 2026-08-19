import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/data/home_feed_models.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../home/presentation/widgets/home_product_card.dart';
import '../../data/shops_models.dart';
import '../shop_navigation.dart';

class ShopDetailOffersSection extends StatelessWidget {
  const ShopDetailOffersSection({super.key, required this.offers});

  final List<ShopOffer> offers;

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) return const SizedBox.shrink();

    final shown = offers.take(2).toList();

    return Row(
      children: [
        for (var i = 0; i < shown.length; i++) ...[
          if (i > 0) HGapPx(10),
          Expanded(
            child: _OfferCard(
              offer: shown[i],
              accent: i == 0 ? AppColors.promoGreen : AppColors.homeNavActive,
            ),
          ),
        ],
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.accent});

  final ShopOffer offer;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.all(r.rw(12)),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            offer.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.3,
            ),
          ),
          VGapPx(4),
          Text(
            offer.subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: r.sp(11),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class ShopDetailLinkRow extends StatelessWidget {
  const ShopDetailLinkRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: r.rh(12)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      VGapPx(4),
                      Text(
                        subtitle!,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: r.sp(18),
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShopDetailAboutSection extends StatefulWidget {
  const ShopDetailAboutSection({
    super.key,
    required this.shopName,
    required this.about,
  });

  final String shopName;
  final String about;

  @override
  State<ShopDetailAboutSection> createState() => _ShopDetailAboutSectionState();
}

class _ShopDetailAboutSectionState extends State<ShopDetailAboutSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'About ${widget.shopName}',
          style: GoogleFonts.inter(
            fontSize: r.sp(16),
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        VGapPx(12),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(r.rw(14)),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.about,
                maxLines: _expanded ? null : 4,
                overflow: _expanded ? null : TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              if (widget.about.length > 140) ...[
                VGapPx(6),
                GestureDetector(
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Text(
                    _expanded ? 'less' : 'more',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                      color: AppColors.homeNavActive,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class ShopDetailGallerySection extends StatelessWidget {
  const ShopDetailGallerySection({super.key, required this.highlights});

  final List<ShopHighlight> highlights;

  @override
  Widget build(BuildContext context) {
    if (highlights.isEmpty) return const SizedBox.shrink();

    final r = context.r;
    final size = r.rw(108);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Gallery',
          style: GoogleFonts.inter(
            fontSize: r.sp(16),
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        VGapPx(12),
        SizedBox(
          height: size + r.sp(28),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: highlights.length,
            separatorBuilder: (_, _) => HGapPx(10),
            itemBuilder: (context, index) {
              final item = highlights[index];
              return SizedBox(
                width: size,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HomeCardImage(
                      width: size,
                      height: size,
                      imageColor: item.imageColor,
                      placeholderIcon:
                          item.placeholderIcon ?? LucideIcons.image,
                      imageUrl: item.imageUrl,
                      borderRadius: BorderRadius.circular(r.radiusLg),
                    ),
                    VGapPx(6),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class ShopDetailRatingsSection extends StatelessWidget {
  const ShopDetailRatingsSection({
    super.key,
    required this.shop,
    required this.reviews,
    this.reviewHighlight,
    this.onSeeAll,
  });

  final ShopItem shop;
  final List<ShopReviewPreview> reviews;
  final String? reviewHighlight;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final rating = shop.rating ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(r.radiusLg),
            child: Ink(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(16),
                vertical: r.rh(16),
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(r.radiusLg),
              ),
              child: Row(
                children: [
                  Text(
                    rating == 0 ? '—' : '${rating.toStringAsFixed(1)}/5',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(22),
                      fontWeight: FontWeight.w800,
                      color: AppColors.promoGreen,
                    ),
                  ),
                  HGapPx(12),
                  Expanded(
                    child: Text(
                      'Based on ${shop.reviewCount ?? '0'} ratings',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    LucideIcons.chevronRight,
                    size: r.sp(18),
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (reviews.isNotEmpty) ...[
          VGapPx(14),
          SizedBox(
            height: r.rw(64),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: reviews.length,
              separatorBuilder: (_, _) => HGapPx(10),
              itemBuilder: (context, index) {
                return _ReviewAvatar(review: reviews[index]);
              },
            ),
          ),
        ],
        if (reviewHighlight != null) ...[
          VGapPx(14),
          _ReviewHighlightCard(text: reviewHighlight!),
        ],
      ],
    );
  }
}

class _ReviewAvatar extends StatelessWidget {
  const _ReviewAvatar({required this.review});

  final ShopReviewPreview review;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(52);
    final high = review.rating >= 4;
    final low = review.rating < 2.5;
    final badgeColor = low
        ? AppColors.error
        : high
        ? AppColors.promoGreen
        : AppColors.warning;

    return SizedBox(
      width: size,
      height: r.rw(64),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: review.backgroundColor,
              borderRadius: BorderRadius.circular(r.radiusMd),
            ),
            alignment: Alignment.center,
            child: Text(
              review.initials,
              style: GoogleFonts.inter(
                fontSize: r.sp(18),
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(6),
                  vertical: r.rh(2),
                ),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(r.radiusXl),
                ),
                child: Text(
                  review.rating.toStringAsFixed(1),
                  style: GoogleFonts.inter(
                    fontSize: r.sp(9),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewHighlightCard extends StatelessWidget {
  const _ReviewHighlightCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Review highlights',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              HGapPx(8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (index) {
                  return Icon(
                    index < 4 ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: r.sp(14),
                    color: const Color(0xFFFBBF24),
                  );
                }),
              ),
            ],
          ),
          VGapPx(8),
          Text(
            text,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class ShopDetailProductsSection extends StatelessWidget {
  const ShopDetailProductsSection({
    super.key,
    required this.products,
    this.onViewAll,
  });

  static const previewCount = 6;

  final List<ShopProductPreview> products;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();

    final r = context.r;
    final preview = products.take(previewCount).toList();
    final showViewAll = onViewAll != null;

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final spacing = r.rw(10);
            final tileWidth = (constraints.maxWidth - spacing) / 2;
            final extent = HomeProductCard.tileHeightForWidth(tileWidth, r);

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: preview.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: spacing,
                mainAxisSpacing: r.rh(12),
                mainAxisExtent: extent,
              ),
              itemBuilder: (context, index) {
                return HomeProductCard(item: _toHomeProduct(preview[index]));
              },
            );
          },
        ),
        if (showViewAll) ...[
          VGapPx(12),
          _ShopViewAllButton(onTap: onViewAll!),
        ],
      ],
    );
  }

  HomeProductItem _toHomeProduct(ShopProductPreview product) {
    return HomeProductItem(
      id: product.id,
      name: product.name,
      shortName: product.name,
      originalPrice: product.price,
      salePrice: product.price,
      discountPercent: 0,
      imageColor: product.imageColor,
      placeholderIcon: product.placeholderIcon,
      imageUrl: product.imageUrl,
    );
  }
}

class _ShopViewAllButton extends StatelessWidget {
  const _ShopViewAllButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(18)),
        child: Ink(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: r.rh(13)),
          decoration: BoxDecoration(
            color: AppColors.homeNavActive.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(r.rw(18)),
            border: Border.all(
              color: AppColors.homeNavActive.withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'View All',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeNavActive,
                ),
              ),
              HGapPx(4),
              Icon(
                LucideIcons.chevronRight,
                size: r.sp(16),
                color: AppColors.homeNavActive,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShopDetailSimilarSection extends StatelessWidget {
  const ShopDetailSimilarSection({super.key, required this.shops});

  final List<ShopItem> shops;

  @override
  Widget build(BuildContext context) {
    if (shops.isEmpty) return const SizedBox.shrink();

    final r = context.r;
    final width = r.rw(168);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'More like this',
                style: GoogleFonts.inter(
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Icon(
              LucideIcons.chevronRight,
              size: r.sp(18),
              color: AppColors.textMuted,
            ),
          ],
        ),
        VGapPx(12),
        SizedBox(
          height: r.rh(108) + r.sp(88),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: shops.length,
            separatorBuilder: (_, _) => HGapPx(12),
            itemBuilder: (context, index) {
              return _SimilarShopCard(shop: shops[index], width: width);
            },
          ),
        ),
      ],
    );
  }
}

class _SimilarShopCard extends StatelessWidget {
  const _SimilarShopCard({required this.shop, required this.width});

  final ShopItem shop;
  final double width;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageHeight = r.rh(108);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => openShopDetail(context, shop.id),
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: SizedBox(
          width: width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  HomeCardImage(
                    width: width,
                    height: imageHeight,
                    imageColor: shop.imageColor,
                    placeholderIcon: shop.placeholderIcon,
                    imageUrl: shop.imageUrl,
                    borderRadius: BorderRadius.circular(r.radiusLg),
                  ),
                  if (shop.offer != null)
                    Positioned(
                      top: r.rh(8),
                      right: r.rw(8),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: width * 0.72),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.rw(7),
                            vertical: r.rh(3),
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.searchChipText,
                            borderRadius: BorderRadius.circular(r.radiusSm),
                          ),
                          child: Text(
                            shop.offer!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(9),
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (shop.supportsDelivery)
                    Positioned(
                      left: r.rw(8),
                      bottom: r.rh(8),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: r.rw(7),
                          vertical: r.rh(3),
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.homeNavActive,
                          borderRadius: BorderRadius.circular(r.radiusSm),
                        ),
                        child: Text(
                          'delivery',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(9),
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              VGapPx(8),
              Text(
                shop.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              VGapPx(3),
              Row(
                children: [
                  Icon(
                    Icons.star_rounded,
                    size: r.sp(12),
                    color: const Color(0xFFFBBF24),
                  ),
                  HGapPx(3),
                  Flexible(
                    child: Text(
                      '${shop.rating?.toStringAsFixed(1) ?? '—'} (${shop.reviewCount ?? '0'})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              VGapPx(2),
              Text(
                [
                  if (shop.distance != null) shop.distance,
                  if (shop.locality != null) shop.locality,
                ].join(', '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
