import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../shops/data/shops_mock_data.dart';
import '../../../shops/presentation/shop_navigation.dart';
import '../../data/cart_formatters.dart';
import '../../data/cart_models.dart';

const _cartAccent = AppColors.promoGreen;

enum CartCategoryFilter { all, delivery, pickup }

class CartHeader extends StatelessWidget {
  const CartHeader({super.key, required this.itemCount, this.onBack});

  final int itemCount;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(8), bottom: 0),
      child: Row(
        children: [
          if (onBack != null) ...[
            AppBackButton(onPressed: onBack!),
            SizedBox(width: r.headerBackGap),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Cart',
                  style: AppText.display(
                    context,
                    color: AppColors.homeNavy,
                  ).copyWith(fontSize: r.sp(22)),
                ),
                if (itemCount > 0)
                  Text(
                    '$itemCount ${itemCount == 1 ? 'item' : 'items'} in your cart',
                    style: AppText.caption(
                      context,
                      color: AppColors.brandOrange,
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

class CartCategoryTabs extends StatelessWidget {
  const CartCategoryTabs({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final CartCategoryFilter selected;
  final ValueChanged<CartCategoryFilter> onSelected;

  static const _labels = {
    CartCategoryFilter.all: 'All',
    CartCategoryFilter.delivery: 'Delivery',
    CartCategoryFilter.pickup: 'Pickup',
  };

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      key: const Key('cart-category-tabs'),
      padding: r.screenPadding.copyWith(top: r.rh(14), bottom: r.rh(10)),
      child: Container(
        padding: EdgeInsets.all(r.rw(4)),
        decoration: BoxDecoration(
          color: AppColors.navySoft,
          borderRadius: BorderRadius.circular(r.rw(999)),
        ),
        child: Row(
          children: CartCategoryFilter.values.map((filter) {
            return Expanded(
              child: _CategoryTab(
                label: _labels[filter]!,
                selected: filter == selected,
                onTap: () => onSelected(filter),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _CategoryTab extends StatelessWidget {
  const _CategoryTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: r.rh(38),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.navy : Colors.transparent,
          borderRadius: BorderRadius.circular(r.rw(999)),
        ),
        child: Text(
          label,
          style: GoogleFonts.figtree(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.navy,
          ),
        ),
      ),
    );
  }
}

class CartSectionLabel extends StatelessWidget {
  const CartSectionLabel({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: r.rh(10)),
      child: Text(
        label,
        style: GoogleFonts.figtree(
          fontSize: r.sp(13),
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class CartCardChrome extends StatelessWidget {
  const CartCardChrome({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(16)),
      ),
      child: child,
    );
  }
}

class CartSellerSection extends StatelessWidget {
  const CartSellerSection({
    super.key,
    required this.group,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
    this.onCheckout,
  });

  final CartSellerGroup group;
  final ValueChanged<String> onIncrement;
  final ValueChanged<String> onDecrement;
  final ValueChanged<String> onRemove;

  /// Null when the screen pins the checkout button itself.
  final VoidCallback? onCheckout;

  @override
  Widget build(BuildContext context) {
    final shop = ShopsMockData.shopById(group.sellerId);
    final locality = shop?.locality ?? shop?.distance ?? group.sellerName;

    return CartCardChrome(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CartStoreHeader(
            sellerName: group.sellerName,
            locality: locality,
            imageColor:
                shop?.imageColor ??
                AppColors.homeNavActive.withValues(alpha: 0.15),
            placeholderIcon: shop?.placeholderIcon ?? LucideIcons.store,
            imageUrl: shop?.imageUrl,
            savedAmount: group.totalSavings > 0 ? group.totalSavings : null,
            onTap: () => openShopDetail(context, group.sellerId),
          ),
          VGapPx(14),
          _CartLineItemsBox(
            items: group.items,
            onIncrement: onIncrement,
            onDecrement: onDecrement,
            onRemove: onRemove,
          ),
          _AddMoreItemsButton(
            onTap: () => openShopDetail(context, group.sellerId),
          ),
          Divider(height: 1, color: AppColors.navySoft),
          VGapPx(12),
          _CartSellerOrderSummary(
            itemCount: group.itemCount,
            itemTotal: group.itemTotal,
            totalMrp: group.totalMrp,
            savings: group.totalSavings,
          ),
          if (onCheckout != null) ...[
            VGapPx(14),
            CartCheckoutButton(onTap: onCheckout!, amount: group.itemTotal),
          ],
        ],
      ),
    );
  }
}

class _CartStoreHeader extends StatelessWidget {
  const _CartStoreHeader({
    required this.sellerName,
    required this.locality,
    required this.imageColor,
    required this.placeholderIcon,
    required this.onTap,
    this.imageUrl,
    this.savedAmount,
  });

  final String sellerName;
  final String locality;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final int? savedAmount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final logoSize = r.rw(40);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeCardImage(
            width: logoSize,
            height: logoSize,
            imageColor: AppColors.brandOrange,
            placeholderIcon: placeholderIcon,
            imageUrl: imageUrl,
            borderRadius: BorderRadius.circular(r.radiusMd),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sellerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: r.sp(16),
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
                if (locality != sellerName) ...[
                  VGapPx(4),
                  Text(
                    locality,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                if (savedAmount != null) ...[
                  VGapPx(6),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(8),
                      vertical: r.rh(3),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.promoGreenBg,
                      borderRadius: BorderRadius.circular(r.rw(999)),
                    ),
                    child: Text(
                      'You save ${CartFormatters.inr(savedAmount!)} with offers',
                      style: AppText.caption(
                        context,
                        color: AppColors.promoGreen,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartLineItemsBox extends StatelessWidget {
  const _CartLineItemsBox({
    required this.items,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final List<CartLineItem> items;
  final ValueChanged<String> onIncrement;
  final ValueChanged<String> onDecrement;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) ...[
              VGapPx(12),
              Divider(height: 1, color: AppColors.navySoft),
              VGapPx(12),
            ],
            CartLineItemRow(
              item: items[i],
              onIncrement: () => onIncrement(items[i].lineKey),
              onDecrement: () => onDecrement(items[i].lineKey),
              onRemove: () => onRemove(items[i].lineKey),
            ),
          ],
        ],
      ),
    );
  }
}

class _CartSellerOrderSummary extends StatelessWidget {
  const _CartSellerOrderSummary({
    required this.itemCount,
    required this.itemTotal,
    required this.totalMrp,
    required this.savings,
  });

  final int itemCount;
  final int itemTotal;
  final int totalMrp;
  final int savings;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final itemLabel = itemCount == 1 ? 'item' : 'items';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bill summary',
          style: GoogleFonts.figtree(
            fontSize: r.sp(14),
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        VGapPx(10),
        _CartBillLine(
          label: 'Items ($itemCount $itemLabel)',
          value: CartFormatters.inr(savings > 0 ? totalMrp : itemTotal),
        ),
        if (savings > 0) ...[
          VGapPx(6),
          _CartBillLine(
            label: 'Discount',
            value: '- ${CartFormatters.inr(savings)}',
            valueColor: _cartAccent,
          ),
        ],
        VGapPx(10),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(12),
            vertical: r.rh(10),
          ),
          decoration: BoxDecoration(
            color: AppColors.brandOrange.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(r.radiusMd),
          ),
          child: _CartBillLine(
            label: 'Items total',
            value: CartFormatters.inr(itemTotal),
            emphasised: true,
          ),
        ),
      ],
    );
  }
}

class _CartBillLine extends StatelessWidget {
  const _CartBillLine({
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasised = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasised;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final weight = emphasised ? FontWeight.w800 : FontWeight.w500;
    final size = r.sp(emphasised ? 14 : 13);

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.figtree(
              fontSize: size,
              fontWeight: weight,
              color: emphasised ? AppColors.navy : AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.figtree(
            fontSize: size,
            fontWeight: emphasised ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? AppColors.navy,
          ),
        ),
      ],
    );
  }
}

class _AddMoreItemsButton extends StatelessWidget {
  const _AddMoreItemsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(r.radiusMd),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: r.rh(14)),
        child: Row(
          children: [
            Icon(
              LucideIcons.plus,
              size: r.sp(16),
              color: AppColors.brandOrange,
            ),
            HGapPx(6),
            Text(
              'Add more items',
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: AppColors.brandOrange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CartCheckoutButton extends StatelessWidget {
  const CartCheckoutButton({super.key, required this.onTap, this.amount});

  final VoidCallback onTap;
  final int? amount;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final style = GoogleFonts.figtree(
      fontSize: r.sp(15),
      fontWeight: FontWeight.w700,
      color: Colors.white,
    );

    return Material(
      color: AppColors.brandOrange,
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: SizedBox(
          width: double.infinity,
          height: r.rh(50),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Checkout', style: style),
              if (amount != null)
                Text('  •  ${CartFormatters.inr(amount!)}', style: style),
            ],
          ),
        ),
      ),
    );
  }
}

class CartLineItemRow extends StatelessWidget {
  const CartLineItemRow({
    super.key,
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartLineItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final hasSavings = item.mrp > item.unitPrice;
    final thumb = r.rw(56);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeCardImage(
          width: thumb,
          height: thumb,
          imageColor: item.imageColor,
          placeholderIcon: item.placeholderIcon,
          imageUrl: item.imageUrl,
          borderRadius: BorderRadius.circular(r.radiusMd),
        ),
        HGapPx(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.productName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.title(context),
              ),
              VGapPx(4),
              // Wraps when the name column is narrow or the text is large.
              Wrap(
                spacing: r.rw(6),
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    CartFormatters.inr(item.lineTotal),
                    style: AppText.price(context),
                  ),
                  if (hasSavings)
                    Text(
                      CartFormatters.inr(item.mrp * item.quantity),
                      style: AppText.caption(
                        context,
                        color: AppColors.textMuted,
                      ).copyWith(decoration: TextDecoration.lineThrough),
                    ),
                ],
              ),
              if (hasSavings) ...[
                VGapPx(4),
                Text(
                  'Saved ${CartFormatters.inr(item.lineSavings)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption(context, color: _cartAccent),
                ),
              ],
            ],
          ),
        ),
        HGapPx(8),
        // At one, "minus" removes the line, so it shows as a bin.
        CartQuantityStepper(
          quantity: item.quantity,
          onIncrement: onIncrement,
          onDecrement: item.quantity > 1 ? onDecrement : onRemove,
        ),
      ],
    );
  }
}

class CartQuantityStepper extends StatelessWidget {
  const CartQuantityStepper({
    super.key,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
  });

  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      height: r.rw(30),
      decoration: BoxDecoration(
        color: AppColors.brandOrange,
        borderRadius: BorderRadius.circular(r.rw(999)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: quantity > 1 ? LucideIcons.minus : LucideIcons.trash2,
            onTap: onDecrement,
          ),
          Container(
            width: r.rw(28),
            alignment: Alignment.center,
            child: Text(
              '$quantity',
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          _StepperButton(icon: LucideIcons.plus, onTap: onIncrement),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusSm),
        child: SizedBox(
          width: r.rw(30),
          height: r.rw(30),
          child: Icon(icon, size: r.sp(14), color: Colors.white),
        ),
      ),
    );
  }
}

/// Opens downwards to take a code, so checkout never leaves the page.
class CartCouponCard extends StatefulWidget {
  const CartCouponCard({
    super.key,
    required this.applied,
    this.couponLabel,
    required this.onSubmit,
    required this.onRemove,
  });

  final bool applied;
  final String? couponLabel;

  /// Returns why the code was refused, or null once it is applied.
  final Future<String?> Function(String code) onSubmit;
  final VoidCallback onRemove;

  @override
  State<CartCouponCard> createState() => _CartCouponCardState();
}

class _CartCouponCardState extends State<CartCouponCard> {
  final _code = TextEditingController();
  bool _open = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text.trim();
    if (code.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.onSubmit(code);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      if (error == null) {
        _open = false;
        _code.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final applied = widget.applied;
    final accent = applied ? _cartAccent : AppColors.navy;

    return CartCardChrome(
      child: Column(
        children: [
          InkWell(
            key: const Key('coupon-toggle'),
            onTap: applied
                ? widget.onRemove
                : () => setState(() {
                    _open = !_open;
                    _error = null;
                  }),
            borderRadius: BorderRadius.circular(r.radiusMd),
            child: Row(
              children: [
                Container(
                  width: r.rw(40),
                  height: r.rw(40),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(r.radiusMd),
                  ),
                  child: Icon(
                    LucideIcons.ticketPercent,
                    size: r.sp(19),
                    color: accent,
                  ),
                ),
                HGapPx(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        applied
                            ? (widget.couponLabel ?? 'Coupon applied')
                            : 'Apply coupon',
                        style: AppText.title(context, color: AppColors.navy),
                      ),
                      Text(
                        applied
                            ? 'Saving on this order'
                            : 'Have a code? Enter it here',
                        style: AppText.caption(
                          context,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (applied)
                  Text('Remove', style: AppText.label(context, color: accent))
                else
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      LucideIcons.chevronDown,
                      size: r.sp(18),
                      color: accent,
                    ),
                  ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: !_open || applied
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: EdgeInsets.only(top: r.rh(12)),
                    child: TextField(
                      key: const Key('coupon-code-field'),
                      controller: _code,
                      autofocus: true,
                      enabled: !_busy,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      // Keeps the field above the keyboard and the pay bar.
                      scrollPadding: EdgeInsets.only(bottom: r.rh(180)),
                      style: AppText.title(context, color: AppColors.navy),
                      decoration: InputDecoration(
                        hintText: 'Enter coupon code',
                        errorText: _error,
                        errorMaxLines: 2,
                        filled: true,
                        fillColor: AppColors.tile,
                        suffixIcon: TextButton(
                          onPressed: _busy ? null : _submit,
                          child: Text(
                            _busy ? 'Checking…' : 'Apply',
                            style: AppText.label(context, color: accent),
                          ),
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

class CartBillDetails extends StatefulWidget {
  const CartBillDetails({
    super.key,
    required this.totalMrp,
    required this.subtotal,
    required this.totalSavings,
    required this.grandTotal,
    required this.itemCount,
    this.deliveryFees = 0,
  });

  final int totalMrp;
  final int subtotal;
  final int totalSavings;
  final int grandTotal;
  final int itemCount;
  final int deliveryFees;

  @override
  State<CartBillDetails> createState() => _CartBillDetailsState();
}

class _CartBillDetailsState extends State<CartBillDetails> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return CartCardChrome(
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Bill details',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(15),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  CartFormatters.inr(widget.grandTotal),
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.homeNavy,
                  ),
                ),
                HGapPx(6),
                AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    LucideIcons.chevronDown,
                    size: r.sp(16),
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              children: [
                VGapPx(12),
                Divider(
                  height: 1,
                  color: AppColors.border.withValues(alpha: 0.85),
                ),
                VGapPx(14),
                _SummaryRow(
                  label: 'Item total (${widget.itemCount})',
                  value: CartFormatters.inr(widget.totalMrp),
                ),
                if (widget.totalSavings > 0) ...[
                  VGapPx(10),
                  _SummaryRow(
                    label: 'Product discount',
                    value: '-${CartFormatters.inr(widget.totalSavings)}',
                    valueColor: _cartAccent,
                  ),
                ],
                VGapPx(10),
                _SummaryRow(
                  label: 'Subtotal',
                  value: CartFormatters.inr(widget.subtotal),
                ),
                if (widget.deliveryFees > 0) ...[
                  VGapPx(10),
                  _SummaryRow(
                    label: 'Delivery fees',
                    value: CartFormatters.inr(widget.deliveryFees),
                  ),
                ],
                VGapPx(14),
                Divider(
                  height: 1,
                  color: AppColors.border.withValues(alpha: 0.85),
                ),
                VGapPx(14),
                Row(
                  children: [
                    Text(
                      'To pay',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      CartFormatters.inr(widget.grandTotal),
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(18),
                        fontWeight: FontWeight.w800,
                        color: AppColors.homeNavy,
                      ),
                    ),
                  ],
                ),
                if (widget.totalSavings > 0) ...[
                  VGapPx(12),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(12),
                      vertical: r.rh(8),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.promoGreenBg,
                      borderRadius: BorderRadius.circular(r.radiusMd),
                    ),
                    child: Text(
                      'You save ${CartFormatters.inr(widget.totalSavings)} on this order',
                      style: AppText.label(
                        context,
                        color: AppColors.promoGreen,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.figtree(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class CartEmptyState extends StatelessWidget {
  const CartEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.maxWidth,
              minHeight: constraints.maxHeight,
            ),
            child: Center(
              child: Padding(
                padding: r.screenPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _EmptyCartIllustration(),
                    VGapPx(28),
                    Text(
                      'Empty Cart',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(24),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    VGapPx(10),
                    Text(
                      "Looks like you haven't added anything yet.\nStart exploring nearby shops!",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textMuted,
                        height: 1.5,
                      ),
                    ),
                    VGapPx(28),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: r.rw(280)),
                      child: Column(
                        children: [
                          _EmptyCartCta(
                            label: 'Start Shopping',
                            onTap: () => context.go(AppRoutes.home),
                          ),
                          VGapPx(8),
                          _EmptyCartCta(
                            label: 'Browse Categories',
                            onTap: () => context.go(AppRoutes.categories),
                            outlined: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyCartCta extends StatelessWidget {
  const _EmptyCartCta({
    required this.label,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusXl);
    final color = AppColors.homeNavActive;

    return SizedBox(
      width: double.infinity,
      height: r.rh(44),
      child: Material(
        color: outlined ? Colors.transparent : color,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: outlined
                  ? Border.all(color: color.withValues(alpha: 0.16))
                  : null,
            ),
            child: Center(
              child: Text(
                label,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w600,
                  color: outlined ? color : Colors.white,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyCartIllustration extends StatelessWidget {
  const _EmptyCartIllustration();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(168);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.homeNavActive.withValues(alpha: 0.16),
                  AppColors.homeNavActive.withValues(alpha: 0.06),
                  AppColors.homeNavActive.withValues(alpha: 0),
                ],
                stops: const [0.32, 0.68, 1],
              ),
            ),
            child: const SizedBox.expand(),
          ),
          Container(
            width: r.rw(108),
            height: r.rw(108),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(
                color: AppColors.homeNavActive.withValues(alpha: 0.08),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.homeNavActive.withValues(alpha: 0.08),
                  blurRadius: r.rw(18),
                  offset: Offset(0, r.rh(6)),
                ),
              ],
            ),
            child: Icon(
              LucideIcons.shoppingBag,
              size: r.sp(42),
              color: AppColors.homeNavActive,
            ),
          ),
        ],
      ),
    );
  }
}

class CartOrderSummary extends StatelessWidget {
  const CartOrderSummary({
    super.key,
    required this.subtotal,
    required this.totalSavings,
    required this.grandTotal,
    this.itemCount = 0,
    this.totalMrp = 0,
  });

  final int subtotal;
  final int totalSavings;
  final int grandTotal;
  final int itemCount;
  final int totalMrp;

  @override
  Widget build(BuildContext context) {
    return CartBillDetails(
      totalMrp: totalMrp > 0 ? totalMrp : subtotal + totalSavings,
      subtotal: subtotal,
      totalSavings: totalSavings,
      grandTotal: grandTotal,
      itemCount: itemCount,
    );
  }
}
