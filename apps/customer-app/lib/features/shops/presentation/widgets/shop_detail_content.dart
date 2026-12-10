import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../cart/application/cart_provider.dart';
import '../../../cart/presentation/cart_navigation.dart';
import '../../../home/data/home_feed_models.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../home/presentation/widgets/home_product_card.dart';
import '../../../home/presentation/widgets/home_section_header.dart';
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
              accent: i == 0 ? AppColors.promoGreen : AppColors.navy,
              icon: i == 0 ? LucideIcons.badgePercent : LucideIcons.gift,
            ),
          ),
        ],
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.accent,
    required this.icon,
  });

  final ShopOffer offer;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.all(r.rw(12)),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: accent.withValues(alpha: 0.12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: r.rw(26),
            height: r.rw(26),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(r.rw(8)),
            ),
            child: Icon(icon, size: r.sp(14), color: accent),
          ),
          HGapPx(10),
          Expanded(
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
    this.icon,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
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
              if (icon != null) ...[
                Container(
                  width: r.rw(38),
                  height: r.rw(38),
                  decoration: BoxDecoration(
                    color: AppColors.navySoft,
                    borderRadius: BorderRadius.circular(r.radiusMd),
                  ),
                  child: Icon(icon, size: r.sp(17), color: AppColors.navy),
                ),
                HGapPx(12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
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
                color: AppColors.navySoft.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(r.radiusLg),
              ),
              child: Row(
                children: [
                  Container(
                    width: r.rw(38),
                    height: r.rw(38),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.star_rounded,
                      size: r.sp(20),
                      color: AppColors.warning,
                    ),
                  ),
                  HGapPx(12),
                  Text(
                    rating == 0 ? '—' : '${rating.toStringAsFixed(1)}/5',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(22),
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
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

class ShopDetailProductsSection extends ConsumerWidget {
  const ShopDetailProductsSection({
    super.key,
    required this.shop,
    required this.products,
    this.title = 'Products',
    this.subtitle = 'From this shop',
    this.icon = LucideIcons.tag,
    this.carousel = false,
    this.isLoading = false,
    this.onViewAll,
    this.enableQuickAdd = true,
  });

  static const previewCount = 10;
  static const compactRowLimit = 4;

  final ShopItem shop;
  final List<ShopProductPreview> products;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool carousel;
  final bool isLoading;
  final VoidCallback? onViewAll;
  final bool enableQuickAdd;

  static int _compactColumnCount(int productCount) => productCount == 3 ? 3 : 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isLoading && products.isEmpty) return const SizedBox.shrink();

    final r = context.r;
    final preview = products.take(previewCount).toList();
    final quickAdd = enableQuickAdd && !carousel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          icon: icon,
          title: title,
          subtitle: subtitle,
          onSeeAll: isLoading ? null : onViewAll,
          padding: r.screenPadding.copyWith(top: 0, bottom: 0),
        ),
        VGapPx(2),
        if (isLoading)
          const _ShopProductsSkeleton()
        else if (carousel)
          _ShopMenuCarousel(products: preview, onItemTap: onViewAll)
        else if (preview.length <= compactRowLimit)
          _ShopProductsCompactGrid(
            shop: shop,
            products: preview,
            quickAdd: quickAdd,
          )
        else
          SizedBox(
            height: HomeProductCard.tileHeight(r),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: r.screenPadding.copyWith(top: 0, bottom: 0),
              physics: const BouncingScrollPhysics(),
              itemCount: preview.length,
              separatorBuilder: (_, _) => HGapPx(10),
              itemBuilder: (context, index) {
                return SizedBox(
                  width: HomeProductCard.tileWidth(r),
                  child: buildShopDetailProductCard(
                    context,
                    ref,
                    shop: shop,
                    product: preview[index],
                    quickAdd: quickAdd,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  static HomeProductItem _toHomeProduct(
    ShopProductPreview product, {
    required String shopId,
  }) {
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
      shopId: shopId,
    );
  }
}

Widget buildShopDetailProductCard(
  BuildContext context,
  WidgetRef ref, {
  required ShopItem shop,
  required ShopProductPreview product,
  required bool quickAdd,
}) {
  final lineKey = '${shop.id}::${product.id}';
  final quantity = ref.watch(
    cartProvider.select(
      (cart) => cart.quantityFor(sellerId: shop.id, productId: product.id),
    ),
  );

  return HomeProductCard(
    item: ShopDetailProductsSection._toHomeProduct(product, shopId: shop.id),
    enableQuickAdd: quickAdd,
    cartQuantity: quantity,
    onAdd: quickAdd
        ? () => addProductToCart(context, ref, product.toProductDetail(shop))
        : null,
    onIncrement: quickAdd
        ? () => ref.read(cartProvider.notifier).incrementQuantity(lineKey)
        : null,
    onDecrement: quickAdd
        ? () => ref.read(cartProvider.notifier).decrementQuantity(lineKey)
        : null,
  );
}

class _ShopProductsSkeleton extends StatelessWidget {
  const _ShopProductsSkeleton();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) HGapPx(10),
            Expanded(
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(r.rw(16)),
                      ),
                    ),
                  ),
                  VGapPx(8),
                  Container(
                    height: r.rh(10),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShopProductsCompactGrid extends ConsumerWidget {
  const _ShopProductsCompactGrid({
    required this.shop,
    required this.products,
    required this.quickAdd,
  });

  final ShopItem shop;
  final List<ShopProductPreview> products;
  final bool quickAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final columns = ShopDetailProductsSection._compactColumnCount(
      products.length,
    );
    final spacing = r.rw(10);

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tileWidth =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;
          final tileHeight = HomeProductCard.tileHeightForWidth(tileWidth, r);

          Widget tile(int index) => SizedBox(
            height: tileHeight,
            child: buildShopDetailProductCard(
              context,
              ref,
              shop: shop,
              product: products[index],
              quickAdd: quickAdd,
            ),
          );

          final rowCount = (products.length / columns).ceil();
          if (rowCount == 1) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < products.length; i++) ...[
                  if (i > 0) HGapPx(10),
                  Expanded(child: tile(i)),
                ],
              ],
            );
          }

          return GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: products.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisExtent: tileHeight,
              mainAxisSpacing: r.rh(8),
              crossAxisSpacing: spacing,
            ),
            itemBuilder: (context, index) => tile(index),
          );
        },
      ),
    );
  }
}

class _ShopMenuCarousel extends StatefulWidget {
  const _ShopMenuCarousel({required this.products, this.onItemTap});

  final List<ShopProductPreview> products;
  final VoidCallback? onItemTap;

  @override
  State<_ShopMenuCarousel> createState() => _ShopMenuCarouselState();
}

class _ShopMenuCarouselState extends State<_ShopMenuCarousel> {
  late final PageController _controller;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.72);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final products = widget.products;
    final imageHeight = r.rh(128);
    final cardHeight = imageHeight + r.rh(52);

    return Column(
      children: [
        SizedBox(
          height: cardHeight,
          child: PageView.builder(
            controller: _controller,
            padEnds: false,
            physics: const BouncingScrollPhysics(),
            itemCount: products.length,
            onPageChanged: (index) => setState(() => _index = index),
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? r.screenPadding.left : r.rw(5),
                  right: index == products.length - 1
                      ? r.screenPadding.right
                      : r.rw(5),
                ),
                child: _MenuCarouselCard(
                  product: products[index],
                  imageHeight: imageHeight,
                  onTap: widget.onItemTap,
                ),
              );
            },
          ),
        ),
        if (products.length > 1) ...[
          VGapPx(12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < products.length; i++) ...[
                if (i > 0) HGapPx(5),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: i == _index ? r.rw(16) : r.rw(6),
                  height: r.rh(6),
                  decoration: BoxDecoration(
                    color: i == _index
                        ? AppColors.homeNavActive
                        : AppColors.border,
                    borderRadius: BorderRadius.circular(r.rw(8)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _MenuCarouselCard extends StatelessWidget {
  const _MenuCarouselCard({
    required this.product,
    required this.imageHeight,
    this.onTap,
  });

  final ShopProductPreview product;
  final double imageHeight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HomeCardImage(
              width: double.infinity,
              height: imageHeight,
              imageColor: product.imageColor,
              placeholderIcon: product.placeholderIcon,
              imageUrl: product.imageUrl,
              borderRadius: BorderRadius.circular(r.radiusLg),
            ),
            VGapPx(8),
            Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
            ),
            VGapPx(2),
            Text(
              product.price,
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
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
