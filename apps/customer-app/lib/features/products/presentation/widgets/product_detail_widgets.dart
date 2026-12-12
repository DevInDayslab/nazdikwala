import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../cart/application/cart_provider.dart';
import '../../../cart/presentation/cart_navigation.dart';
import '../../data/product_models.dart';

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
      padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How do you want to receive your order?',
            style: GoogleFonts.figtree(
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
                      color: isSelected ? AppColors.tile : AppColors.surface,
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
                        CircleAvatar(
                          radius: r.rw(18),
                          backgroundColor: isSelected
                              ? AppColors.homeNavActive
                              : AppColors.tile,
                          child: Icon(
                            option.type == ProductFulfillmentType.pickup
                                ? LucideIcons.store
                                : LucideIcons.bike,
                            size: r.sp(17),
                            color: isSelected
                                ? Colors.white
                                : AppColors.homeNavy,
                          ),
                        ),
                        HGapPx(12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                option.title,
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(14),
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              VGapPx(2),
                              Text(
                                option.subtitle,
                                style: GoogleFonts.figtree(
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
  const ProductDetailBottomBar({super.key, required this.product});

  final ProductDetail product;

  @override
  ConsumerState<ProductDetailBottomBar> createState() =>
      _ProductDetailBottomBarState();
}

class _ProductDetailBottomBarState
    extends ConsumerState<ProductDetailBottomBar> {
  Timer? _toastTimer;
  bool _showAddedToast = false;
  bool _notifying = false;
  bool _notified = false;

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

  Future<void> _addToCart() async {
    await addProductToCart(context, ref, widget.product);
    if (!mounted) return;
    if (ref.read(cartProvider).items.any((item) => item.lineKey == _lineKey)) {
      _showAddedPopup();
    }
  }

  Future<void> _notifyRestock() async {
    if (_notifying || _notified) return;
    setState(() => _notifying = true);
    try {
      await ref
          .read(apiClientProvider)
          .postJson('/v1/products/${widget.product.id}/restock-requests');
      if (!mounted) return;
      setState(() {
        _notified = true;
        _notifying = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _notifying = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final cart = ref.watch(cartProvider);
    final quantity = cart.quantityFor(
      sellerId: widget.product.seller.shopId,
      productId: widget.product.id,
    );
    final isInCart = quantity > 0;
    final showQty = widget.product.isAvailable && isInCart;
    final count = cart.totalItemCount;
    final barHeight = r.rh(50);

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.screenPadding.left,
        r.rh(12),
        r.screenPadding.right,
        r.rh(12),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: r.rw(12),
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
                _CartIconButton(count: count, onTap: () => goToCart(context)),
                HGapPx(10),
                if (showQty) ...[
                  Expanded(
                    child: _ProductQtyStepper(
                      quantity: quantity,
                      height: barHeight,
                      onDecrement: () => ref
                          .read(cartProvider.notifier)
                          .decrementQuantity(_lineKey),
                      onIncrement: () => ref
                          .read(cartProvider.notifier)
                          .incrementQuantity(_lineKey),
                    ),
                  ),
                  HGapPx(10),
                ],
                Expanded(
                  child: SizedBox(
                    height: barHeight,
                    child: FilledButton(
                      onPressed: widget.product.isAvailable
                          ? (isInCart ? () => goToCart(context) : _addToCart)
                          : (_notifying ? null : _notifyRestock),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.homeNavActive,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(r.radiusLg),
                        ),
                      ),
                      child: Text(
                        widget.product.isAvailable
                            ? (isInCart ? 'View Cart' : 'Add to Cart')
                            : (_notified ? 'We will notify you' : 'Notify me'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w800,
                        ),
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

class _CartIconButton extends StatelessWidget {
  const _CartIconButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(50);

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.radiusMd),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.95)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: Icon(
                  LucideIcons.shoppingCart,
                  size: r.sp(20),
                  color: AppColors.textPrimary,
                ),
              ),
              if (count > 0)
                Positioned(
                  top: r.rh(4),
                  right: r.rw(4),
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: r.rw(16),
                      minHeight: r.rw(16),
                    ),
                    padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(r.rw(8)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(9),
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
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

class _ProductQtyStepper extends StatelessWidget {
  const _ProductQtyStepper({
    required this.quantity,
    required this.height,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final double height;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusMd),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.95)),
      ),
      child: Row(
        children: [
          _QtyIconButton(
            key: const Key('product-detail-qty-decrement'),
            icon: LucideIcons.minus,
            onTap: onDecrement,
          ),
          Expanded(
            child: Text(
              '$quantity',
              key: const Key('product-detail-qty'),
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          _QtyIconButton(
            key: const Key('product-detail-qty-increment'),
            icon: LucideIcons.plus,
            onTap: onIncrement,
          ),
        ],
      ),
    );
  }
}

class _QtyIconButton extends StatelessWidget {
  const _QtyIconButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      width: r.rw(44),
      height: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r.radiusMd),
          child: Icon(icon, size: r.sp(16), color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _AddedToCartPopup extends StatelessWidget {
  const _AddedToCartPopup({required this.visible, required this.productName});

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
                          style: GoogleFonts.figtree(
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
                          style: GoogleFonts.figtree(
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
