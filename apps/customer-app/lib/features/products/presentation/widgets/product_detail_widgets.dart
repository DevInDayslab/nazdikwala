import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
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
  bool _notifying = false;
  bool _notified = false;

  String get _lineKey =>
      '${widget.product.seller.shopId}::${widget.product.id}';

  Future<void> _addToCart() => addProductToCart(context, ref, widget.product);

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
    final product = widget.product;
    final cart = ref.watch(cartProvider);
    final quantity = cart.quantityFor(
      sellerId: product.seller.shopId,
      productId: product.id,
    );
    final showQty = product.isAvailable && quantity > 0;
    final barHeight = r.rh(48);
    final size = product.quantityLabel?.trim() ?? '';

    return Container(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(10), r.rw(16), r.rh(10)),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (size.isNotEmpty)
                        Text(
                          size,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label(context),
                        ),
                      Text.rich(
                        TextSpan(
                          text: product.salePrice,
                          style: AppText.price(context),
                          children: [
                            if (product.mrp != product.salePrice)
                              const TextSpan(text: '  '),
                            if (product.mrp != product.salePrice)
                              TextSpan(
                                text: product.mrp,
                                style:
                                    AppText.caption(
                                      context,
                                      color: AppColors.textMuted,
                                    ).copyWith(
                                      decoration: TextDecoration.lineThrough,
                                    ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        'Inclusive of all taxes',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption(context),
                      ),
                    ],
                  ),
                ),
                HGapPx(12),
                SizedBox(
                  width: r.rw(156),
                  height: barHeight,
                  child: showQty
                      ? _ProductQtyStepper(
                          quantity: quantity,
                          height: barHeight,
                          onDecrement: () => ref
                              .read(cartProvider.notifier)
                              .decrementQuantity(_lineKey),
                          onIncrement: () => ref
                              .read(cartProvider.notifier)
                              .incrementQuantity(_lineKey),
                        )
                      : FilledButton(
                          onPressed: product.isAvailable
                              ? _addToCart
                              : (_notifying ? null : _notifyRestock),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.homeNavActive,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(horizontal: r.rw(8)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(r.rw(12)),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              product.isAvailable
                                  ? 'Add to Cart'
                                  : (_notified
                                        ? 'We will notify you'
                                        : 'Notify me'),
                              style: AppText.title(
                                context,
                                color: Colors.white,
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
        color: AppColors.homeNavActive,
        borderRadius: BorderRadius.circular(r.rw(12)),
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
                color: Colors.white,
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
          child: Icon(icon, size: r.sp(16), color: Colors.white),
        ),
      ),
    );
  }
}
