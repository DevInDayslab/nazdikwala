import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/cart_formatters.dart';
import '../../data/checkout_constants.dart';

class CheckoutHeader extends StatelessWidget {
  const CheckoutHeader({
    super.key,
    required this.onBack,
  });

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(8), bottom: r.rh(4)),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(
              LucideIcons.arrowLeft,
              size: r.iconMd,
              color: AppColors.textPrimary,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          HGapPx(12),
          Text(
            'Checkout',
            style: GoogleFonts.inter(
              fontSize: r.sp(20),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class CheckoutCard extends StatelessWidget {
  const CheckoutCard({
    super.key,
    required this.child,
    this.padding,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: padding ?? EdgeInsets.all(r.rw(16)),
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
      child: child,
    );
  }
}

class CheckoutOrderSummaryCard extends StatelessWidget {
  const CheckoutOrderSummaryCard({
    super.key,
    required this.itemCount,
    required this.sellerName,
    required this.itemTotal,
  });

  final int itemCount;
  final String sellerName;
  final int itemTotal;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return CheckoutCard(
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
          VGapPx(8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '$itemCount ${itemCount == 1 ? 'item' : 'items'} · $sellerName',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              HGapPx(12),
              Text(
                CartFormatters.inr(itemTotal),
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class CheckoutAddressCard extends StatelessWidget {
  const CheckoutAddressCard({
    super.key,
    required this.addressLine,
    required this.onChange,
  });

  final String addressLine;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return CheckoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.mapPin,
                size: r.sp(16),
                color: AppColors.homeNavActive,
              ),
              HGapPx(8),
              Expanded(
                child: Text(
                  'Delivery Address',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: onChange,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Change',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeNavActive,
                  ),
                ),
              ),
            ],
          ),
          VGapPx(8),
          Text(
            addressLine,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class CheckoutDeliveryFeeCard extends StatelessWidget {
  const CheckoutDeliveryFeeCard({
    super.key,
    required this.deliveryFee,
  });

  final int deliveryFee;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return CheckoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.truck,
                size: r.sp(16),
                color: AppColors.homeNavActive,
              ),
              HGapPx(8),
              Text(
                'Delivery Partner Fee',
                style: GoogleFonts.inter(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          VGapPx(10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Standard delivery',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              Text(
                CartFormatters.inr(deliveryFee),
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class CheckoutPaymentCard extends StatelessWidget {
  const CheckoutPaymentCard({
    super.key,
    required this.selectedMethod,
    required this.onMethodSelected,
  });

  final CheckoutPaymentMethod selectedMethod;
  final ValueChanged<CheckoutPaymentMethod> onMethodSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return CheckoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pay with Razorpay',
            style: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(14),
          Wrap(
            spacing: r.rw(10),
            runSpacing: r.rh(10),
            children: [
              _PaymentChip(
                label: 'UPI',
                selected: selectedMethod == CheckoutPaymentMethod.upi,
                onTap: () => onMethodSelected(CheckoutPaymentMethod.upi),
              ),
              _PaymentChip(
                label: 'Cards',
                selected: selectedMethod == CheckoutPaymentMethod.cards,
                onTap: () => onMethodSelected(CheckoutPaymentMethod.cards),
              ),
              _PaymentChip(
                label: 'Netbanking',
                selected: selectedMethod == CheckoutPaymentMethod.netbanking,
                onTap: () => onMethodSelected(CheckoutPaymentMethod.netbanking),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentChip extends StatelessWidget {
  const _PaymentChip({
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(18),
            vertical: r.rh(10),
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.homeNavActive.withValues(alpha: 0.08)
                : AppColors.homeBg,
            borderRadius: BorderRadius.circular(r.radiusMd),
            border: Border.all(
              color: selected
                  ? AppColors.homeNavActive
                  : AppColors.border.withValues(alpha: 0.9),
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w600,
              color: selected
                  ? AppColors.homeNavActive
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class CheckoutTotalCard extends StatelessWidget {
  const CheckoutTotalCard({
    super.key,
    required this.totalPayable,
  });

  final int totalPayable;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return CheckoutCard(
      child: Row(
        children: [
          Text(
            'Total Payable',
            style: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          Text(
            CartFormatters.inr(totalPayable),
            style: GoogleFonts.inter(
              fontSize: r.sp(18),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class CheckoutBottomBar extends StatelessWidget {
  const CheckoutBottomBar({
    super.key,
    required this.totalPayable,
    required this.onProceed,
  });

  final int totalPayable;
  final VoidCallback onProceed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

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
        child: FilledButton(
          onPressed: onProceed,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.homeNavActive,
            foregroundColor: Colors.white,
            minimumSize: Size(double.infinity, r.rh(52)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.radiusLg),
            ),
          ),
          child: Text(
            'Proceed to Pay ${CartFormatters.inr(totalPayable)}',
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
