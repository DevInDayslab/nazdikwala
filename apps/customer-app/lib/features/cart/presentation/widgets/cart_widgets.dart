import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../shops/data/shops_mock_data.dart';
import '../../application/checkout_delivery_provider.dart';
import '../../data/cart_formatters.dart';
import '../../data/cart_models.dart';
import '../../data/checkout_delivery_models.dart';

// Blinkit-inspired cart accent.
const _cartAccent = AppColors.promoGreen;
const _cartAccentBg = AppColors.promoGreenBg;

class CartHeader extends StatelessWidget {
  const CartHeader({
    super.key,
    required this.itemCount,
  });

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(10), bottom: r.rh(4)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'My Cart',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(24),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    HGapPx(8),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.rw(8),
                        vertical: r.rh(3),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.homeNavActive.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(r.radiusSm),
                      ),
                      child: Text(
                        '$itemCount',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w800,
                          color: AppColors.homeNavActive,
                        ),
                      ),
                    ),
                  ],
                ),
                VGapPx(4),
                Text(
                  'Review items before checkout',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(10),
              vertical: r.rh(6),
            ),
            decoration: BoxDecoration(
              color: _cartAccentBg,
              borderRadius: BorderRadius.circular(r.radiusMd),
              border: Border.all(
                color: _cartAccent.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.zap,
                  size: r.sp(13),
                  color: _cartAccent,
                ),
                HGapPx(4),
                Text(
                  'Fast delivery',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w700,
                    color: _cartAccent,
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

class CartDeliveryStrip extends StatelessWidget {
  const CartDeliveryStrip({
    super.key,
    required this.addressLabel,
    required this.addressLine,
  });

  final String addressLabel;
  final String addressLine;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: r.rh(8), bottom: 0),
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(14),
        vertical: r.rh(12),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          Container(
            width: r.rw(36),
            height: r.rw(36),
            decoration: BoxDecoration(
              color: AppColors.homeNavActive.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(r.radiusSm),
            ),
            child: Icon(
              LucideIcons.mapPin,
              size: r.sp(16),
              color: AppColors.homeNavActive,
            ),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delivering to',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                VGapPx(2),
                Text(
                  '$addressLabel · $addressLine',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            LucideIcons.chevronRight,
            size: r.sp(16),
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class CartSavingsBanner extends StatelessWidget {
  const CartSavingsBanner({
    super.key,
    required this.totalSavings,
  });

  final int totalSavings;

  @override
  Widget build(BuildContext context) {
    if (totalSavings <= 0) return const SizedBox.shrink();

    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: r.rh(12), bottom: 0),
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(14),
        vertical: r.rh(12),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _cartAccent.withValues(alpha: 0.12),
            _cartAccentBg,
          ],
        ),
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: _cartAccent.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: r.rw(32),
            height: r.rw(32),
            decoration: BoxDecoration(
              color: _cartAccent.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              LucideIcons.partyPopper,
              size: r.sp(16),
              color: _cartAccent,
            ),
          ),
          HGapPx(10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
                children: [
                  const TextSpan(text: 'You saved '),
                  TextSpan(
                    text: CartFormatters.inr(totalSavings),
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w800,
                      color: _cartAccent,
                    ),
                  ),
                  const TextSpan(text: ' on this order!'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CartSellerSection extends ConsumerWidget {
  const CartSellerSection({
    super.key,
    required this.group,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
    required this.onCheckout,
    required this.addressLabel,
    required this.addressLine,
  });

  final CartSellerGroup group;
  final ValueChanged<String> onIncrement;
  final ValueChanged<String> onDecrement;
  final ValueChanged<String> onRemove;
  final VoidCallback onCheckout;
  final String addressLabel;
  final String addressLine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final shop = ShopsMockData.shopById(group.sellerId);
    final avatarSize = r.rw(32);
    final deliveryConfig = checkoutDeliveryConfigFor(group);
    final deliverySelection =
        watchCheckoutDeliverySelection(ref, group.sellerId);
    final deliveryNotifier = checkoutDeliveryNotifier(ref, group.sellerId);
    final resolvedSelection = resolvedDeliverySelectionFor(
      group,
      deliverySelection,
    );
    final deliveryFee = checkoutDeliveryFee(
      group: group,
      selection: resolvedSelection,
    );
    final sellerTotal = checkoutTotalPayable(
      group: group,
      selection: resolvedSelection,
    );
    final isDelivery = resolvedSelection.isDelivery;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(12),
            offset: Offset(0, r.rh(3)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              r.rw(14),
              r.rh(12),
              r.rw(14),
              r.rh(10),
            ),
            child: Row(
              children: [
                HomeCardImage(
                  width: avatarSize,
                  height: avatarSize,
                  imageColor: shop?.imageColor ??
                      AppColors.homeNavActive.withValues(alpha: 0.15),
                  placeholderIcon:
                      shop?.placeholderIcon ?? LucideIcons.store,
                  imageUrl: shop?.imageUrl,
                  borderRadius: BorderRadius.circular(r.radiusSm),
                ),
                HGapPx(10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.sellerName,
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
                        '${group.itemCount} ${group.itemCount == 1 ? 'item' : 'items'}'
                        '${group.totalSavings > 0 ? ' · Saved ${CartFormatters.inr(group.totalSavings)}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w500,
                          color: group.totalSavings > 0
                              ? _cartAccent
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Subtotal',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(10),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      CartFormatters.inr(group.itemTotal),
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.border.withValues(alpha: 0.6),
          ),
          ...group.items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final isLast = index == group.items.length - 1;

            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(14),
                    vertical: r.rh(12),
                  ),
                  child: CartLineItemRow(
                    item: item,
                    onIncrement: () => onIncrement(item.lineKey),
                    onDecrement: () => onDecrement(item.lineKey),
                    onRemove: () => onRemove(item.lineKey),
                  ),
                ),
                if (!isLast)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: r.rw(14),
                    endIndent: r.rw(14),
                    color: AppColors.border.withValues(alpha: 0.5),
                  ),
              ],
            );
          }),
          if (deliveryConfig.supportsPickup || deliveryConfig.supportsDelivery)
            Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(14),
                r.rh(4),
                r.rw(14),
                r.rh(10),
              ),
              child: CartSellerDeliverySelector(
                config: deliveryConfig,
                selection: resolvedSelection,
                onModeSelected: deliveryNotifier.setMode,
              ),
            ),
          if (isDelivery) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(14),
                0,
                r.rw(14),
                r.rh(10),
              ),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(10),
                  vertical: r.rh(8),
                ),
                decoration: BoxDecoration(
                  color: AppColors.homeBg,
                  borderRadius: BorderRadius.circular(r.radiusSm),
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.mapPin,
                      size: r.sp(13),
                      color: AppColors.homeNavActive,
                    ),
                    HGapPx(8),
                    Expanded(
                      child: Text(
                        '$addressLabel · $addressLine',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.border.withValues(alpha: 0.6),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              r.rw(14),
              r.rh(10),
              r.rw(14),
              r.rh(4),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shop total',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (deliveryFee > 0) ...[
                        VGapPx(2),
                        Text(
                          'incl. ${CartFormatters.inr(deliveryFee)} delivery',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(10),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  CartFormatters.inr(sellerTotal),
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(r.rw(12)),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onCheckout,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.homeNavActive,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: r.rh(12)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(r.radiusMd),
                  ),
                ),
                icon: Icon(LucideIcons.shoppingBag, size: r.sp(16)),
                label: Text(
                  'Checkout from ${group.sellerName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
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

class CartSellerDeliverySelector extends StatelessWidget {
  const CartSellerDeliverySelector({
    super.key,
    required this.config,
    required this.selection,
    required this.onModeSelected,
  });

  final CheckoutDeliveryConfig config;
  final CheckoutDeliverySelection selection;
  final ValueChanged<CheckoutDeliveryMode> onModeSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final options = <_SellerDeliveryChipData>[
      if (config.supportsPickup)
        _SellerDeliveryChipData(
          mode: CheckoutDeliveryMode.pickup,
          label: config.pickupLabel,
          icon: LucideIcons.store,
        ),
      if (config.supportsDelivery)
        _SellerDeliveryChipData(
          mode: CheckoutDeliveryMode.deliveryToAddress,
          label: config.deliveryLabel,
          icon: LucideIcons.truck,
        ),
    ];

    if (options.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How to receive',
          style: GoogleFonts.inter(
            fontSize: r.sp(11),
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        VGapPx(8),
        Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) HGapPx(8),
              Expanded(
                child: _SellerDeliveryChip(
                  data: options[i],
                  selected: selection.mode == options[i].mode,
                  onTap: () => onModeSelected(options[i].mode),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _SellerDeliveryChipData {
  const _SellerDeliveryChipData({
    required this.mode,
    required this.label,
    required this.icon,
  });

  final CheckoutDeliveryMode mode;
  final String label;
  final IconData icon;
}

class _SellerDeliveryChip extends StatelessWidget {
  const _SellerDeliveryChip({
    required this.data,
    required this.selected,
    required this.onTap,
  });

  final _SellerDeliveryChipData data;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusSm),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(8),
            vertical: r.rh(10),
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.homeNavActive.withValues(alpha: 0.08)
                : AppColors.homeBg,
            borderRadius: BorderRadius.circular(r.radiusSm),
            border: Border.all(
              color: selected
                  ? AppColors.homeNavActive
                  : AppColors.border.withValues(alpha: 0.8),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                data.icon,
                size: r.sp(13),
                color: selected
                    ? AppColors.homeNavActive
                    : AppColors.textMuted,
              ),
              HGapPx(6),
              Flexible(
                child: Text(
                  data.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? AppColors.homeNavActive
                        : AppColors.textSecondary,
                    height: 1.2,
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
    final imageSize = r.rw(72);
    final hasSavings = item.mrp > item.unitPrice;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeCardImage(
          width: imageSize,
          height: imageSize,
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
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
              VGapPx(6),
              Row(
                children: [
                  Text(
                    CartFormatters.inr(item.unitPrice),
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (hasSavings) ...[
                    HGapPx(6),
                    Text(
                      CartFormatters.inr(item.mrp),
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: AppColors.textMuted,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    CartFormatters.inr(item.lineTotal),
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              if (hasSavings) ...[
                VGapPx(4),
                Text(
                  'Saved ${CartFormatters.inr(item.lineSavings)}',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w600,
                    color: _cartAccent,
                  ),
                ),
              ],
              VGapPx(10),
              Row(
                children: [
                  CartQuantityStepper(
                    quantity: item.quantity,
                    onIncrement: onIncrement,
                    onDecrement: onDecrement,
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: onRemove,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: EdgeInsets.all(r.rw(4)),
                      child: Icon(
                        LucideIcons.trash2,
                        size: r.sp(15),
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
      height: r.rw(32),
      decoration: BoxDecoration(
        color: _cartAccentBg,
        borderRadius: BorderRadius.circular(r.radiusSm),
        border: Border.all(color: _cartAccent.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: LucideIcons.minus,
            onTap: onDecrement,
          ),
          Container(
            width: r.rw(30),
            alignment: Alignment.center,
            child: Text(
              '$quantity',
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w800,
                color: _cartAccent,
              ),
            ),
          ),
          _StepperButton(
            icon: LucideIcons.plus,
            onTap: onIncrement,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.onTap,
  });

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
          width: r.rw(32),
          height: r.rw(32),
          child: Icon(icon, size: r.sp(14), color: _cartAccent),
        ),
      ),
    );
  }
}

class CartCouponCard extends StatelessWidget {
  const CartCouponCard({
    super.key,
    required this.applied,
    required this.onApply,
  });

  final bool applied;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onApply,
      child: Container(
        margin: r.screenPadding.copyWith(top: 0, bottom: 0),
        padding: EdgeInsets.symmetric(
          horizontal: r.rw(14),
          vertical: r.rh(14),
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.radiusLg),
          border: Border.all(
            color: applied
                ? _cartAccent.withValues(alpha: 0.4)
                : AppColors.brandOrange.withValues(alpha: 0.35),
            width: applied ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: r.rw(36),
              height: r.rw(36),
              decoration: BoxDecoration(
                color: (applied ? _cartAccent : AppColors.brandOrange)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(r.radiusSm),
              ),
              child: Icon(
                LucideIcons.ticket,
                size: r.sp(18),
                color: applied ? _cartAccent : AppColors.brandOrange,
              ),
            ),
            HGapPx(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    applied ? 'Coupon applied!' : 'Apply coupon',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    applied
                        ? 'NAZDIK10 discount active'
                        : 'Save more with available offers',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(10),
                vertical: r.rh(6),
              ),
              decoration: BoxDecoration(
                color: applied
                    ? _cartAccent.withValues(alpha: 0.1)
                    : AppColors.homeNavActive.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(r.radiusSm),
              ),
              child: Text(
                applied ? 'Remove' : 'Apply',
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w700,
                  color: applied ? _cartAccent : AppColors.homeNavActive,
                ),
              ),
            ),
          ],
        ),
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

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(r.radiusLg),
              bottom: Radius.circular(_expanded ? 0 : r.radiusLg),
            ),
            child: Padding(
              padding: EdgeInsets.all(r.rw(16)),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.receiptText,
                    size: r.sp(18),
                    color: AppColors.textSecondary,
                  ),
                  HGapPx(10),
                  Expanded(
                    child: Text(
                      'Bill details',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    CartFormatters.inr(widget.grandTotal),
                    style: GoogleFonts.inter(
                      fontSize: r.sp(15),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  HGapPx(6),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      LucideIcons.chevronDown,
                      size: r.sp(18),
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(16),
                0,
                r.rw(16),
                r.rh(16),
              ),
              child: Column(
                children: [
                  Divider(
                    height: 1,
                    color: AppColors.border.withValues(alpha: 0.7),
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
                    color: AppColors.border.withValues(alpha: 0.7),
                  ),
                  VGapPx(14),
                  Row(
                    children: [
                      Text(
                        'To pay',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        CartFormatters.inr(widget.grandTotal),
                        style: GoogleFonts.inter(
                          fontSize: r.sp(18),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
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

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: r.screenPadding.copyWith(top: r.rh(48)),
        child: Column(
          children: [
            Container(
              width: r.rw(120),
              height: r.rw(120),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.homeNavActive.withValues(alpha: 0.12),
                    _cartAccentBg,
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.shoppingBag,
                size: r.sp(48),
                color: AppColors.homeNavActive,
              ),
            ),
            VGapPx(28),
            Text(
              'Your cart is empty',
              style: GoogleFonts.inter(
                fontSize: r.sp(22),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(10),
            Text(
              'Discover products from nearby stores\nand add them to your cart.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
                height: 1.5,
              ),
            ),
            VGapPx(32),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => context.go(AppRoutes.shopsNearYou),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.homeNavActive,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: r.rh(14)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(r.radiusLg),
                  ),
                ),
                icon: Icon(LucideIcons.store, size: r.sp(18)),
                label: Text(
                  'Browse stores',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            VGapPx(16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => context.go(AppRoutes.home),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.homeNavActive,
                  side: BorderSide(
                    color: AppColors.homeNavActive.withValues(alpha: 0.35),
                  ),
                  padding: EdgeInsets.symmetric(vertical: r.rh(14)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(r.radiusLg),
                  ),
                ),
                icon: Icon(LucideIcons.house, size: r.sp(18)),
                label: Text(
                  'Back to home',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Kept for backward compatibility with any external references.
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
