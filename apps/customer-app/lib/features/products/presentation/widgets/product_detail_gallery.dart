import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/product_models.dart';
import 'product_detail_chrome.dart';

class ProductDetailGallery extends StatefulWidget {
  const ProductDetailGallery({
    super.key,
    required this.product,
    required this.height,
    required this.wishlisted,
    required this.onBack,
    required this.onToggleWishlist,
    required this.onShare,
    required this.onMore,
  });

  final ProductDetail product;
  final double height;
  final bool wishlisted;
  final VoidCallback onBack;
  final VoidCallback onToggleWishlist;
  final VoidCallback onShare;
  final VoidCallback onMore;

  static double coverHeightFor(AppResponsive r) => r.rh(312);

  static BorderRadius imageRadiusFor(AppResponsive r) =>
      BorderRadius.vertical(bottom: Radius.circular(r.rw(28)));

  @override
  State<ProductDetailGallery> createState() => _ProductDetailGalleryState();
}

class _ProductDetailGalleryState extends State<ProductDetailGallery> {
  late final PageController _controller;
  int _index = 0;

  List<String> get _images => widget.product.galleryImages;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final topInset = MediaQuery.paddingOf(context).top;
    final images = _images;
    final count = images.isEmpty ? 1 : images.length;
    final radius = ProductDetailGallery.imageRadiusFor(r);

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: count,
              onPageChanged: (value) => setState(() => _index = value),
              itemBuilder: (context, index) {
                return ColoredBox(
                  color: const Color(0xFFF3F4F6),
                  child: HomeCardImage(
                    width: double.infinity,
                    height: widget.height,
                    imageColor: widget.product.imageColor,
                    placeholderIcon: widget.product.placeholderIcon,
                    imageUrl: images.isEmpty
                        ? widget.product.imageUrl
                        : images[index],
                    borderRadius: BorderRadius.zero,
                  ),
                );
              },
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: topInset + r.rh(96),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x99000000), Colors.transparent],
                  ),
                ),
              ),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 168,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0x99000000),
                      Color(0xE6000000),
                    ],
                    stops: [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
            if (count > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: r.rh(78),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(count.clamp(1, 10), (index) {
                    final active = index == _index;
                    return Container(
                      width: r.rw(active ? 7 : 6),
                      height: r.rw(active ? 7 : 6),
                      margin: EdgeInsets.symmetric(horizontal: r.rw(3)),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.45),
                      ),
                    );
                  }),
                ),
              ),
            Positioned(
              left: r.screenPadding.left,
              right: r.screenPadding.right,
              bottom: r.rh(18),
              child: _HeroOverlayCopy(product: widget.product),
            ),
            Positioned(
              top: topInset + r.rh(8),
              left: r.screenPadding.left,
              right: r.screenPadding.right,
              child: Row(
                children: [
                  ProductDetailCircleButton(
                    key: const Key('product-detail-back'),
                    icon: LucideIcons.arrowLeft,
                    onTap: widget.onBack,
                  ),
                  const Spacer(),
                  ProductDetailCircleButton(
                    key: const Key('product-detail-wishlist'),
                    icon: LucideIcons.heart,
                    filled: widget.wishlisted,
                    onTap: widget.onToggleWishlist,
                  ),
                  HGapPx(8),
                  ProductDetailCircleButton(
                    key: const Key('product-detail-share'),
                    icon: LucideIcons.share2,
                    onTap: widget.onShare,
                  ),
                  HGapPx(8),
                  ProductDetailCircleButton(
                    icon: LucideIcons.ellipsisVertical,
                    onTap: widget.onMore,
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

class _HeroOverlayCopy extends StatelessWidget {
  const _HeroOverlayCopy({required this.product});

  final ProductDetail product;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          product.name,
          key: const Key('product-detail-hero-title'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.figtree(
            fontSize: r.sp(20),
            fontWeight: FontWeight.w800,
            height: 1.2,
            color: Colors.white,
            shadows: const [
              Shadow(
                color: Color(0x66000000),
                blurRadius: 8,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
        VGapPx(6),
        Text(
          '${product.salePrice}  ·  ${product.netQuantityDisplay}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.figtree(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.92),
            shadows: const [
              Shadow(
                color: Color(0x66000000),
                blurRadius: 6,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
