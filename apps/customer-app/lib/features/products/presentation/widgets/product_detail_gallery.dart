import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/product_models.dart';
import 'product_detail_chrome.dart';
import 'product_detail_widgets.dart';
import 'product_photo_viewer.dart';

class ProductDetailGallery extends StatefulWidget {
  const ProductDetailGallery({
    super.key,
    required this.product,
    required this.photos,
    required this.height,
    required this.wishlisted,
    required this.onBack,
    required this.onToggleWishlist,
    required this.onShare,
    required this.onMore,
  });

  final ProductDetail product;
  final List<String> photos;
  final double height;
  final bool wishlisted;
  final VoidCallback onBack;
  final VoidCallback onToggleWishlist;
  final VoidCallback onShare;
  final VoidCallback onMore;

  static double coverHeightFor(AppResponsive r) => r.rh(376);

  static BorderRadius imageRadiusFor(AppResponsive r) =>
      BorderRadius.vertical(bottom: Radius.circular(r.rw(28)));

  @override
  State<ProductDetailGallery> createState() => _ProductDetailGalleryState();
}

class _ProductDetailGalleryState extends State<ProductDetailGallery> {
  late final PageController _controller;
  int _index = 0;

  List<String> get _images => widget.photos;

  Future<void> _openFullScreen(int index) async {
    final last = await showProductPhotoViewer(
      context,
      photos: _images,
      initialIndex: index,
      footer: ProductDetailBottomBar(product: widget.product),
    );
    // Leave the carousel on the photo the shopper ended on.
    if (last != null && _controller.hasClients) _controller.jumpToPage(last);
  }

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

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: ProductDetailGallery.imageRadiusFor(r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: const Color(0xFFF3F4F6),
              child: Padding(
                // Clear of the buttons above and the dots below.
                padding: EdgeInsets.only(
                  top: topInset + r.rh(52),
                  bottom: count > 1 ? r.rh(34) : r.rh(8),
                ),
                child: PageView.builder(
                  controller: _controller,
                  itemCount: count,
                  onPageChanged: (value) => setState(() => _index = value),
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      key: ValueKey('product-photo-$index'),
                      onTap: images.isEmpty
                          ? null
                          : () => _openFullScreen(index),
                      child: HomeCardImage(
                        width: MediaQuery.sizeOf(context).width,
                        height: widget.height,
                        fit: BoxFit.contain,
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
              ),
            ),
            // Keeps the status bar and buttons readable.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: topInset + r.rh(96),
              child: const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x33000000), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            if (count > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: r.rh(14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(count.clamp(1, 10), (index) {
                    return Container(
                      width: r.rw(6),
                      height: r.rw(6),
                      margin: EdgeInsets.symmetric(horizontal: r.rw(3)),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index == _index
                            ? AppColors.navy
                            : AppColors.border,
                      ),
                    );
                  }),
                ),
              ),
            Positioned(
              top: topInset + r.rh(8),
              left: r.screenPadding.left,
              right: r.screenPadding.right,
              child: Row(
                children: [
                  ProductDetailCircleButton(
                    key: const Key('product-detail-back'),
                    icon: CupertinoIcons.back,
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
