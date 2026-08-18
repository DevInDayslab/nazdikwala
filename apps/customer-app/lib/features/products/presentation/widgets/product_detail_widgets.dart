import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../cart/application/cart_provider.dart';
import '../../../cart/presentation/cart_navigation.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../shops/presentation/shop_navigation.dart';
import '../../data/product_models.dart';

class ProductDetailGallery extends StatefulWidget {
  const ProductDetailGallery({
    super.key,
    required this.product,
  });

  final ProductDetail product;

  @override
  State<ProductDetailGallery> createState() => _ProductDetailGalleryState();
}

class _ProductDetailGalleryState extends State<ProductDetailGallery> {
  int _selectedIndex = 0;

  List<String> get _images {
    if (widget.product.galleryImageUrls.isNotEmpty) {
      return widget.product.galleryImageUrls;
    }
    if (widget.product.imageUrl != null) {
      return [widget.product.imageUrl!];
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final images = _images;
    final mainHeight = r.rh(220);

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        children: [
          Stack(
            children: [
              HomeCardImage(
                width: double.infinity,
                height: mainHeight,
                imageColor: widget.product.imageColor,
                placeholderIcon: widget.product.placeholderIcon,
                imageUrl: images.isNotEmpty ? images[_selectedIndex] : null,
                borderRadius: BorderRadius.circular(r.radiusLg),
                badge: widget.product.badgeLabel != null
                    ? _ImageBadge(label: widget.product.badgeLabel!)
                    : null,
              ),
            ],
          ),
          if (images.length > 1) ...[
            VGapPx(12),
            SizedBox(
              height: r.rw(56),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: images.length > 3 ? 4 : images.length,
                separatorBuilder: (_, _) => HGapPx(8),
                itemBuilder: (context, index) {
                  if (index == 3 && images.length > 3) {
                    return _MoreImagesThumb(
                      count: images.length - 3,
                      size: r.rw(56),
                    );
                  }

                  final isSelected = index == _selectedIndex;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedIndex = index),
                    child: Container(
                      width: r.rw(56),
                      height: r.rw(56),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(r.radiusMd),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.homeNavActive
                              : AppColors.border,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(r.radiusMd - 1),
                        child: Image.network(
                          images[index],
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => ColoredBox(
                            color: widget.product.imageColor,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ImageBadge extends StatelessWidget {
  const _ImageBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(8),
        vertical: r.rh(4),
      ),
      decoration: BoxDecoration(
        color: AppColors.brandOrange,
        borderRadius: BorderRadius.circular(r.radiusSm),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: r.sp(10),
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _MoreImagesThumb extends StatelessWidget {
  const _MoreImagesThumb({
    required this.count,
    required this.size,
  });

  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(r.radiusMd),
      ),
      alignment: Alignment.center,
      child: Text(
        '+$count',
        style: GoogleFonts.inter(
          fontSize: r.sp(14),
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class ProductDetailInfo extends StatelessWidget {
  const ProductDetailInfo({
    super.key,
    required this.product,
  });

  final ProductDetail product;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (product.isVerified)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(8),
                vertical: r.rh(4),
              ),
              decoration: BoxDecoration(
                color: AppColors.promoGreenBg,
                borderRadius: BorderRadius.circular(r.radiusSm),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_rounded,
                    size: r.sp(12),
                    color: AppColors.promoGreen,
                  ),
                  HGapPx(4),
                  Text(
                    'Verified Product',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(10),
                      fontWeight: FontWeight.w700,
                      color: AppColors.promoGreen,
                    ),
                  ),
                ],
              ),
            ),
          if (product.isVerified) VGapPx(10),
          Text(
            product.name,
            style: GoogleFonts.inter(
              fontSize: r.sp(20),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
          VGapPx(6),
          Row(
            children: [
              Expanded(
                child: Text(
                  product.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              HGapPx(8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.star_rounded,
                    size: r.sp(14),
                    color: AppColors.warning,
                  ),
                  HGapPx(2),
                  Text(
                    '${product.rating.toStringAsFixed(1)}★ (${_formatCount(product.reviewCount)})',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatCount(int count) {
    final text = count.toString();
    if (text.length <= 3) return text;
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(text[i]);
    }
    return buffer.toString();
  }
}

class ProductDetailPricingCard extends StatefulWidget {
  const ProductDetailPricingCard({
    super.key,
    required this.product,
  });

  final ProductDetail product;

  @override
  State<ProductDetailPricingCard> createState() =>
      _ProductDetailPricingCardState();
}

class _ProductDetailPricingCardState extends State<ProductDetailPricingCard> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _remaining = widget.product.dealDuration ?? Duration.zero;
    if (_remaining > Duration.zero) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          if (_remaining > Duration.zero) {
            _remaining -= const Duration(seconds: 1);
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final product = widget.product;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'MRP ${product.mrp}',
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
              decoration: TextDecoration.lineThrough,
              decorationColor: AppColors.textMuted,
            ),
          ),
          VGapPx(4),
          Text(
            product.salePrice,
            style: GoogleFonts.inter(
              fontSize: r.sp(28),
              fontWeight: FontWeight.w800,
              color: AppColors.promoGreen,
              height: 1.1,
            ),
          ),
          VGapPx(8),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(10),
              vertical: r.rh(5),
            ),
            decoration: BoxDecoration(
              color: AppColors.promoGreenBg,
              borderRadius: BorderRadius.circular(r.radiusSm),
            ),
            child: Text(
              product.savingsLabel,
              style: GoogleFonts.inter(
                fontSize: r.sp(11),
                fontWeight: FontWeight.w700,
                color: AppColors.promoGreen,
              ),
            ),
          ),
          if (product.dealDuration != null) ...[
            VGapPx(12),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(12),
                vertical: r.rh(10),
              ),
              decoration: BoxDecoration(
                color: AppColors.warningBg,
                borderRadius: BorderRadius.circular(r.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.clock,
                    size: r.sp(14),
                    color: AppColors.brandOrange,
                  ),
                  HGapPx(8),
                  Text(
                    'Deal expires in',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatDuration(_remaining),
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w800,
                      color: AppColors.brandOrange,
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

  String _formatDuration(Duration duration) {
    final hours = duration.inHours.remainder(24).toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }
}

class ProductDetailSellerCard extends StatelessWidget {
  const ProductDetailSellerCard({
    super.key,
    required this.seller,
  });

  final ProductSellerInfo seller;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(44);

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(12)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => openShopDetail(context, seller.shopId),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(avatarSize / 2),
              child: seller.imageUrl != null
                  ? Image.network(
                      seller.imageUrl!,
                      width: avatarSize,
                      height: avatarSize,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _SellerAvatar(
                        seller: seller,
                        size: avatarSize,
                      ),
                    )
                  : _SellerAvatar(seller: seller, size: avatarSize),
            ),
          ),
          HGapPx(12),
          Expanded(
            child: GestureDetector(
              onTap: () => openShopDetail(context, seller.shopId),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    seller.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    '${seller.rating.toStringAsFixed(1)}★ · ${seller.distance}',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          OutlinedButton.icon(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.homeNavActive,
              side: const BorderSide(color: AppColors.homeNavActive),
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(12),
                vertical: r.rh(8),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(r.radiusXl),
              ),
            ),
            icon: Icon(LucideIcons.phone, size: r.sp(14)),
            label: Text(
              'Call',
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SellerAvatar extends StatelessWidget {
  const _SellerAvatar({
    required this.seller,
    required this.size,
  });

  final ProductSellerInfo seller;
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: size,
      height: size,
      color: seller.imageColor,
      child: Icon(
        seller.placeholderIcon,
        size: r.sp(20),
        color: Colors.white.withValues(alpha: 0.9),
      ),
    );
  }
}

class ProductDetailFulfillmentSection extends StatelessWidget {
  const ProductDetailFulfillmentSection({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<ProductFulfillmentOption> options;
  final ProductFulfillmentType selected;
  final ValueChanged<ProductFulfillmentType> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How do you want to receive your order?',
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(12),
          ...options.map((option) {
            final isSelected = option.type == selected;
            return Padding(
              padding: EdgeInsets.only(bottom: r.rh(10)),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onSelected(option.type),
                  borderRadius: BorderRadius.circular(r.radiusLg),
                  child: Ink(
                    padding: EdgeInsets.all(r.rw(14)),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(r.radiusLg),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.homeNavActive
                            : AppColors.border,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                option.title,
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(14),
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              VGapPx(2),
                              Text(
                                option.subtitle,
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(12),
                                  fontWeight: FontWeight.w400,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: r.rw(20),
                          height: r.rw(20),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.homeNavActive
                                  : AppColors.border,
                              width: 2,
                            ),
                          ),
                          child: isSelected
                              ? Center(
                                  child: Container(
                                    width: r.rw(10),
                                    height: r.rw(10),
                                    decoration: const BoxDecoration(
                                      color: AppColors.homeNavActive,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class ProductDetailBottomBar extends ConsumerStatefulWidget {
  const ProductDetailBottomBar({
    super.key,
    required this.product,
  });

  final ProductDetail product;

  @override
  ConsumerState<ProductDetailBottomBar> createState() =>
      _ProductDetailBottomBarState();
}

class _ProductDetailBottomBarState extends ConsumerState<ProductDetailBottomBar> {
  Timer? _toastTimer;
  bool _showAddedToast = false;

  String get _lineKey =>
      '${widget.product.seller.shopId}::${widget.product.id}';

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  void _showAddedPopup() {
    _toastTimer?.cancel();
    setState(() => _showAddedToast = true);
    _toastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _showAddedToast = false);
      }
    });
  }

  void _addToCart({required bool goToCartAfter}) {
    ref.read(cartProvider.notifier).addProduct(widget.product);

    if (goToCartAfter) {
      goToCart(context);
      return;
    }

    _showAddedPopup();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isInCart = ref.watch(
      cartProvider.select(
        (cart) => cart.items.any((item) => item.lineKey == _lineKey),
      ),
    );

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.screenPadding.left,
        r.rh(12),
        r.screenPadding.right,
        r.rh(12),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: r.rw(10),
            offset: Offset(0, -r.rh(2)),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _AddedToCartPopup(
              visible: _showAddedToast,
              productName: widget.product.name,
            ),
            if (_showAddedToast) VGapPx(10),
            Row(
              children: [
                Expanded(
                  child: isInCart
                      ? OutlinedButton.icon(
                          onPressed: () => goToCart(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.homeNavActive,
                            side: const BorderSide(
                              color: AppColors.homeNavActive,
                            ),
                            padding: EdgeInsets.symmetric(vertical: r.rh(14)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(r.radiusLg),
                            ),
                          ),
                          icon: Icon(LucideIcons.shoppingBag, size: r.sp(16)),
                          label: Text(
                            'View Cart',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(14),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : OutlinedButton.icon(
                          onPressed: () => _addToCart(goToCartAfter: false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.homeNavActive,
                            side: const BorderSide(
                              color: AppColors.homeNavActive,
                            ),
                            padding: EdgeInsets.symmetric(vertical: r.rh(14)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(r.radiusLg),
                            ),
                          ),
                          icon: Icon(
                            LucideIcons.shoppingCart,
                            size: r.sp(16),
                          ),
                          label: Text(
                            'Add to Cart',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(14),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                ),
                HGapPx(12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _addToCart(goToCartAfter: true),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.homeNavActive,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: r.rh(14)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(r.radiusLg),
                      ),
                    ),
                    icon: Icon(LucideIcons.zap, size: r.sp(16)),
                    label: Text(
                      'Buy Now',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AddedToCartPopup extends StatelessWidget {
  const _AddedToCartPopup({
    required this.visible,
    required this.productName,
  });

  final bool visible;
  final String productName;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return SizeTransition(
          sizeFactor: animation,
          alignment: Alignment.topCenter,
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      child: visible
          ? Container(
              key: const ValueKey('added-to-cart-popup'),
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(14),
                vertical: r.rh(12),
              ),
              decoration: BoxDecoration(
                color: AppColors.successBg,
                borderRadius: BorderRadius.circular(r.radiusLg),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: r.rw(28),
                    height: r.rw(28),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.circleCheck,
                      size: r.sp(16),
                      color: AppColors.success,
                    ),
                  ),
                  HGapPx(10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Added to cart',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                        VGapPx(2),
                        Text(
                          productName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(key: ValueKey('added-to-cart-empty')),
    );
  }
}

class ProductBreadcrumbs extends StatelessWidget {
  const ProductBreadcrumbs({
    super.key,
    required this.items,
  });

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: r.rw(4),
        children: [
          for (var i = 0; i < items.length; i++) ...[
            Text(
              items[i],
              style: GoogleFonts.inter(
                fontSize: r.sp(11),
                fontWeight: FontWeight.w500,
                color: i == items.length - 1
                    ? AppColors.textSecondary
                    : AppColors.textMuted,
              ),
            ),
            if (i < items.length - 1)
              Icon(
                LucideIcons.chevronRight,
                size: r.sp(12),
                color: AppColors.textMuted,
              ),
          ],
        ],
      ),
    );
  }
}
