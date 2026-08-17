import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/cart_formatters.dart';
import '../../data/cart_models.dart';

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
      padding: r.screenPadding.copyWith(top: r.rh(8), bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Cart ($itemCount ${itemCount == 1 ? 'Item' : 'Items'})',
            style: GoogleFonts.inter(
              fontSize: r.sp(22),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(4),
          Text(
            'Items from multiple sellers',
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class CartSellerSection extends StatelessWidget {
  const CartSellerSection({
    super.key,
    required this.group,
    required this.onIncrement,
    required this.onDecrement,
    required this.onCheckout,
  });

  final CartSellerGroup group;
  final ValueChanged<String> onIncrement;
  final ValueChanged<String> onDecrement;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.store,
                size: r.sp(14),
                color: AppColors.homeNavActive,
              ),
              HGapPx(6),
              Expanded(
                child: Text(
                  group.sellerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeNavActive,
                  ),
                ),
              ),
            ],
          ),
          VGapPx(14),
          ...group.items.map((item) {
            return Padding(
              padding: EdgeInsets.only(bottom: r.rh(14)),
              child: CartLineItemRow(
                item: item,
                onIncrement: () => onIncrement(item.lineKey),
                onDecrement: () => onDecrement(item.lineKey),
              ),
            );
          }),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  'Item total: ${CartFormatters.inr(group.itemTotal)}',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              HGapPx(8),
              Flexible(
                child: FilledButton(
                  onPressed: onCheckout,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.homeNavActive,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(12),
                      vertical: r.rh(10),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(r.radiusLg),
                    ),
                  ),
                  child: Text(
                    'Checkout from ${group.sellerName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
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
  });

  final CartLineItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(64);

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
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),
              VGapPx(4),
              Text(
                CartFormatters.inr(item.unitPrice),
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        HGapPx(8),
        _QuantityStepper(
          quantity: item.quantity,
          onIncrement: onIncrement,
          onDecrement: onDecrement,
        ),
      ],
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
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
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: LucideIcons.minus,
            onTap: onDecrement,
          ),
          Container(
            width: r.rw(28),
            alignment: Alignment.center,
            child: Text(
              '$quantity',
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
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
          width: r.rw(30),
          height: r.rw(30),
          child: Icon(icon, size: r.sp(14), color: AppColors.textSecondary),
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

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(14),
        vertical: r.rh(14),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          Icon(
            LucideIcons.ticket,
            size: r.sp(18),
            color: AppColors.brandOrange,
          ),
          HGapPx(10),
          Expanded(
            child: Text(
              applied ? 'Coupon applied' : 'Apply Coupon',
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: onApply,
            child: Text(
              applied ? 'Remove' : 'Apply',
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: AppColors.homeNavActive,
              ),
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
  });

  final int subtotal;
  final int totalSavings;
  final int grandTotal;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order Summary',
            style: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(14),
          _SummaryRow(
            label: 'Subtotal',
            value: CartFormatters.inr(subtotal),
          ),
          VGapPx(8),
          _SummaryRow(
            label: 'Total Savings',
            value: '-${CartFormatters.inr(totalSavings)}',
            valueColor: AppColors.promoGreen,
          ),
          VGapPx(12),
          Divider(color: AppColors.border.withValues(alpha: 0.9)),
          VGapPx(12),
          Row(
            children: [
              Text(
                'Grand Total',
                style: GoogleFonts.inter(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                CartFormatters.inr(grandTotal),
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
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const Spacer(),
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

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: r.rw(72),
              height: r.rw(72),
              decoration: BoxDecoration(
                color: AppColors.homeNavActive.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.shoppingCart,
                size: r.sp(32),
                color: AppColors.homeNavActive,
              ),
            ),
            VGapPx(20),
            Text(
              'Your cart is empty',
              style: GoogleFonts.inter(
                fontSize: r.sp(20),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(8),
            Text(
              'Add products from nearby stores to buy from multiple sellers in one place.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
