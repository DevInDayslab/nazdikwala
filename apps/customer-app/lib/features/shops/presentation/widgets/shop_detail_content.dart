import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../cart/application/cart_provider.dart';
import '../../../cart/presentation/cart_navigation.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../home/presentation/widgets/home_section_header.dart';
import '../../data/shops_models.dart';
import '../shop_navigation.dart';

class ShopDetailOffersSection extends StatelessWidget {
  const ShopDetailOffersSection({super.key, required this.offers});

  final List<ShopOffer> offers;

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < offers.length && i < 2; i++) ...[
          if (i > 0) VGapPx(8),
          _OfferBanner(offer: offers[i]),
        ],
      ],
    );
  }
}

/// Warm, single-line offer strip: orange tag, bold headline, short detail.
class _OfferBanner extends StatelessWidget {
  const _OfferBanner({required this.offer});

  final ShopOffer offer;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: r.rw(14), vertical: r.rh(12)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r.radiusLg),
        gradient: LinearGradient(
          colors: [
            AppColors.brandOrange.withValues(alpha: 0.12),
            AppColors.brandOrange.withValues(alpha: 0.03),
          ],
        ),
        border: Border.all(
          color: AppColors.brandOrange.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: r.rw(30),
            height: r.rw(30),
            decoration: BoxDecoration(
              color: AppColors.brandOrange,
              borderRadius: BorderRadius.circular(r.rw(9)),
            ),
            child: Icon(
              LucideIcons.badgePercent,
              size: r.sp(16),
              color: Colors.white,
            ),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  offer.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandOrange,
                    height: 1.2,
                  ),
                ),
                if (offer.subtitle.isNotEmpty)
                  Text(
                    offer.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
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
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    if (subtitle != null) ...[
                      VGapPx(4),
                      Text(
                        subtitle!,
                        style: GoogleFonts.figtree(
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
          style: GoogleFonts.figtree(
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
                style: GoogleFonts.figtree(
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
                    style: GoogleFonts.figtree(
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
          style: GoogleFonts.figtree(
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
                      style: GoogleFonts.figtree(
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
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(22),
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  HGapPx(12),
                  Expanded(
                    child: Text(
                      'Based on ${shop.reviewCount ?? '0'} ratings',
                      style: GoogleFonts.figtree(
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
              style: GoogleFonts.figtree(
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
                  style: GoogleFonts.figtree(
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
                  style: GoogleFonts.figtree(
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
            style: GoogleFonts.figtree(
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

class ShopDetailProductsSection extends StatefulWidget {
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
    this.onChat,
  });

  final ShopItem shop;
  final List<ShopProductPreview> products;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool carousel;
  final bool isLoading;
  final VoidCallback? onViewAll;
  final bool enableQuickAdd;

  /// Offered from the empty state when the shop has nothing listed yet.
  final VoidCallback? onChat;

  @override
  State<ShopDetailProductsSection> createState() =>
      _ShopDetailProductsSectionState();
}

class _ShopDetailProductsSectionState extends State<ShopDetailProductsSection> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoading && widget.products.isEmpty) {
      return _ShopCatalogueEmpty(
        title: 'No ${widget.title.toLowerCase()} yet',
        onChat: widget.onChat,
      );
    }

    final categories = <String>{
      for (final product in widget.products)
        if ((product.category ?? '').trim().isNotEmpty)
          product.category!.trim(),
    }.toList();
    final selected = categories.contains(_category) ? _category : null;
    final shown = selected == null
        ? widget.products
        : widget.products.where((p) => p.category?.trim() == selected).toList();

    return _ShopProductsBody(
      shop: widget.shop,
      products: shown,
      title: widget.title,
      subtitle: widget.subtitle,
      icon: widget.icon,
      carousel: widget.carousel,
      isLoading: widget.isLoading,
      onViewAll: widget.onViewAll,
      enableQuickAdd: widget.enableQuickAdd,
      chips: widget.isLoading || categories.isEmpty
          ? null
          : _CategoryChips(
              categories: categories,
              selected: selected,
              onSelected: (value) => setState(() => _category = value),
            ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  final List<String> categories;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final labels = <String?>[null, ...categories];

    return SizedBox(
      height:
          MediaQuery.textScalerOf(context).scale(r.sp(13)) * 1.25 + r.rh(18),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: r.screenPadding.copyWith(top: 0, bottom: 0),
        physics: const BouncingScrollPhysics(),
        itemCount: labels.length,
        separatorBuilder: (_, _) => HGapPx(8),
        itemBuilder: (context, index) {
          final value = labels[index];
          final isSelected = value == selected;
          return Semantics(
            selected: isSelected,
            button: true,
            child: GestureDetector(
              onTap: () => onSelected(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(horizontal: r.rw(14)),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.navy : AppColors.surface,
                  borderRadius: BorderRadius.circular(r.rw(20)),
                  border: Border.all(
                    color: isSelected ? AppColors.navy : AppColors.border,
                  ),
                ),
                child: Text(
                  value ?? 'All',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(13),
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : AppColors.navy,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Nothing listed yet: a calm illustration and a way to reach the shop.
class _ShopCatalogueEmpty extends StatelessWidget {
  const _ShopCatalogueEmpty({required this.title, this.onChat});

  final String title;
  final VoidCallback? onChat;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        r.screenPadding.left,
        r.rh(8),
        r.screenPadding.right,
        r.rh(16),
      ),
      child: Column(
        children: [
          Container(
            width: r.rw(120),
            height: r.rw(96),
            decoration: BoxDecoration(
              color: AppColors.navySoft,
              borderRadius: BorderRadius.circular(r.rw(60)),
            ),
            padding: EdgeInsets.all(r.rw(14)),
            child: Image.asset(
              'assets/images/home/icons3d/parcel-box.png',
              fit: BoxFit.contain,
            ),
          ),
          VGapPx(14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: r.sp(19),
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          VGapPx(6),
          Text(
            "This shop hasn't added anything here yet. Check back soon, or ask them directly.",
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          if (onChat != null) ...[
            VGapPx(16),
            FilledButton.icon(
              onPressed: onChat,
              icon: Icon(LucideIcons.messageCircle, size: r.sp(18)),
              label: Text(
                'Chat with shop',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
                minimumSize: Size(r.rw(220), r.rh(48)),
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShopProductsBody extends ConsumerWidget {
  const _ShopProductsBody({
    required this.shop,
    required this.products,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.carousel,
    required this.isLoading,
    required this.onViewAll,
    required this.enableQuickAdd,
    this.chips,
  });

  final Widget? chips;

  static const previewCount = 10;

  final ShopItem shop;
  final List<ShopProductPreview> products;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool carousel;
  final bool isLoading;
  final VoidCallback? onViewAll;
  final bool enableQuickAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        if (chips != null) ...[chips!, VGapPx(12)],
        if (isLoading)
          const _ShopProductsSkeleton()
        else if (carousel)
          _ShopMenuCarousel(products: preview, onItemTap: onViewAll)
        else
          _ShopProductRail(shop: shop, products: preview, quickAdd: quickAdd),
      ],
    );
  }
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
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
            ),
            VGapPx(2),
            Text(
              product.price,
              style: GoogleFonts.figtree(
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
                style: GoogleFonts.figtree(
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
                            style: GoogleFonts.figtree(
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
                          style: GoogleFonts.figtree(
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
                style: GoogleFonts.figtree(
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
                      style: GoogleFonts.figtree(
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
                style: GoogleFonts.figtree(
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

/// Horizontal rail of fixed-width product cards, the same at any count.
class _ShopProductRail extends StatelessWidget {
  const _ShopProductRail({
    required this.shop,
    required this.products,
    required this.quickAdd,
  });

  final ShopItem shop;
  final List<ShopProductPreview> products;
  final bool quickAdd;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    // Three cards across, as in the design, with a hint of the next.
    final available =
        MediaQuery.sizeOf(context).width -
        r.screenPadding.left -
        r.screenPadding.right;
    final width = ((available - r.rw(20)) / 3).clamp(r.rw(104), r.rw(140));
    final height =
        (width - r.rw(16)) * 0.82 +
        scaler.scale(r.sp(12.5)) * 1.3 * 2 +
        scaler.scale(r.sp(14)) * 1.3 +
        (quickAdd ? r.rh(30) + r.rh(8) : 0) +
        r.rh(34);

    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(
          r.screenPadding.left,
          r.rh(2),
          r.screenPadding.right,
          r.rh(6),
        ),
        physics: const BouncingScrollPhysics(),
        itemCount: products.length,
        separatorBuilder: (_, _) => HGapPx(10),
        itemBuilder: (context, index) => SizedBox(
          width: width,
          child: _ShopProductTile(
            shop: shop,
            product: products[index],
            quickAdd: quickAdd,
          ),
        ),
      ),
    );
  }
}

class _ShopProductTile extends ConsumerWidget {
  const _ShopProductTile({
    required this.shop,
    required this.product,
    required this.quickAdd,
  });

  final ShopItem shop;
  final ShopProductPreview product;
  final bool quickAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final lineKey = '${shop.id}::${product.id}';
    final quantity = ref.watch(
      cartProvider.select(
        (cart) => cart.quantityFor(sellerId: shop.id, productId: product.id),
      ),
    );

    return Container(
      padding: EdgeInsets.all(r.rw(8)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.navySoft),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: r.rw(12),
            offset: Offset(0, r.rh(4)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, c) => HomeCardImage(
              width: c.maxWidth,
              height: c.maxWidth * 0.82,
              imageColor: product.imageColor,
              placeholderIcon: product.placeholderIcon,
              imageUrl: product.imageUrl,
              borderRadius: BorderRadius.circular(r.radiusMd),
            ),
          ),
          VGapPx(8),
          Text(
            product.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.figtree(
              fontSize: r.sp(12.5),
              fontWeight: FontWeight.w500,
              color: AppColors.navy,
              height: 1.3,
            ),
          ),
          const Spacer(),
          Text(
            product.price,
            maxLines: 1,
            style: GoogleFonts.figtree(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
              height: 1.3,
            ),
          ),
          if (quickAdd) ...[
            VGapPx(8),
            SizedBox(
              height: r.rh(30),
              width: double.infinity,
              child: quantity > 0
                  ? _QuantityStepper(
                      quantity: quantity,
                      onDecrement: () => ref
                          .read(cartProvider.notifier)
                          .decrementQuantity(lineKey),
                      onIncrement: () => ref
                          .read(cartProvider.notifier)
                          .incrementQuantity(lineKey),
                    )
                  : OutlinedButton(
                      onPressed: () => addProductToCart(
                        context,
                        ref,
                        product.toProductDetail(shop),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        foregroundColor: AppColors.navy,
                        side: const BorderSide(
                          color: AppColors.navy,
                          width: 1.3,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        'ADD',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    Widget button(IconData icon, String label, VoidCallback onTap) => Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: r.rw(34),
          height: double.infinity,
          child: Icon(icon, size: r.sp(15), color: Colors.white),
        ),
      ),
    );

    return Material(
      color: AppColors.navy,
      shape: const StadiumBorder(),
      child: Row(
        children: [
          button(LucideIcons.minus, 'Remove one', onDecrement),
          Expanded(
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          button(LucideIcons.plus, 'Add one', onIncrement),
        ],
      ),
    );
  }
}
