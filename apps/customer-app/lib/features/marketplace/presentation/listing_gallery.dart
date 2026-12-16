import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../home/presentation/widgets/home_card_image.dart';
import '../../products/presentation/widgets/product_detail_chrome.dart';
import '../../products/presentation/widgets/product_detail_gallery.dart';
import '../../products/presentation/widgets/product_photo_viewer.dart';
import '../data/listing_models.dart';

/// The ad's photos, laid out like the product page's gallery. A tap opens the
/// same full-screen viewer (thumbnails and pinch to zoom).
class ListingGallery extends StatefulWidget {
  const ListingGallery({
    super.key,
    required this.listing,
    required this.onBack,
    required this.onShare,
    this.onChat,
    this.menu,
  });

  final Listing listing;
  final VoidCallback onBack;
  final VoidCallback onShare;

  /// Null when this ad cannot be chatted about (own, sold or removed).
  final VoidCallback? onChat;

  /// Report and block, for other people's ads.
  final Widget? menu;

  @override
  State<ListingGallery> createState() => _ListingGalleryState();
}

class _ListingGalleryState extends State<ListingGallery> {
  final _controller = PageController();
  var _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openFullScreen(int index) async {
    final last = await showProductPhotoViewer(
      context,
      photos: widget.listing.images,
      initialIndex: index,
      footer: _ViewerFooter(listing: widget.listing, onChat: widget.onChat),
    );
    if (last != null && _controller.hasClients) _controller.jumpToPage(last);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final topInset = MediaQuery.paddingOf(context).top;
    final width = MediaQuery.sizeOf(context).width;
    final height = ProductDetailGallery.coverHeightFor(r);
    final images = widget.listing.images;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // White status bar text over the photo.
      value: SystemUiOverlayStyle.light,
      child: SizedBox(
        height: height,
        child: ClipRRect(
          borderRadius: ProductDetailGallery.imageRadiusFor(r),
          child: ColoredBox(
            color: AppColors.tile,
            child: Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  controller: _controller,
                  // Loads the next photo before it is swiped to.
                  allowImplicitScrolling: true,
                  itemCount: images.length,
                  onPageChanged: (value) => setState(() => _index = value),
                  itemBuilder: (context, index) => Semantics(
                    button: true,
                    label: 'View photo ${index + 1} full screen',
                    child: GestureDetector(
                      key: ValueKey('listing-photo-$index'),
                      onTap: () => _openFullScreen(index),
                      child: HomeCardImage(
                        // Sizes the decode for a landscape photo cropped to
                        // fill; the pager still sets the on-screen width.
                        width: math.max(width, height * 1.5),
                        height: height,
                        fit: BoxFit.cover,
                        imageColor: AppColors.tile,
                        placeholderIcon: LucideIcons.image,
                        imageUrl: images[index],
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                  ),
                ),
                // Keeps the status bar and buttons readable on any photo.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: topInset + r.rh(72),
                  child: const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x59000000), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ),
                if (images.length > 1)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: r.rh(14),
                    child: Center(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: r.rw(5),
                          vertical: r.rw(5),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(r.rw(20)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < images.length; i++)
                              Container(
                                width: r.rw(6),
                                height: r.rw(6),
                                margin: EdgeInsets.symmetric(
                                  horizontal: r.rw(3),
                                ),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i == _index
                                      ? Colors.white
                                      : Colors.white54,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: topInset + r.rh(8),
                  left: r.screenPadding.left,
                  right: r.screenPadding.right,
                  child: Row(
                    children: [
                      ProductDetailCircleButton(
                        icon: CupertinoIcons.back,
                        onTap: widget.onBack,
                      ),
                      const Spacer(),
                      ProductDetailCircleButton(
                        icon: LucideIcons.share2,
                        onTap: widget.onShare,
                      ),
                      if (widget.menu != null) ...[HGapPx(8), widget.menu!],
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

class _ViewerFooter extends StatelessWidget {
  const _ViewerFooter({required this.listing, this.onChat});

  final Listing listing;
  final VoidCallback? onChat;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.all(r.rw(14)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(listing.priceLabel, style: AppText.price(context)),
                    Text(listing.title, style: AppText.label(context)),
                  ],
                ),
              ),
              if (onChat != null) ...[
                HGapPx(12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    onChat!();
                  },
                  icon: const Icon(LucideIcons.messageCircle),
                  label: const Text('Chat'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
