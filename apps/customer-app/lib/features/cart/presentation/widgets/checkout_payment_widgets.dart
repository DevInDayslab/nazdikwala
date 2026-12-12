import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/cart_formatters.dart';
import '../../data/checkout_constants.dart';
import 'checkout_widgets.dart';

class CheckoutTotalCard extends StatefulWidget {
  const CheckoutTotalCard({
    super.key,
    required this.itemTotal,
    required this.deliveryFee,
    required this.totalPayable,
    this.savings = 0,
    this.couponDiscount = 0,
  });

  final int itemTotal;
  final int deliveryFee;
  final int totalPayable;
  final int savings;
  final int couponDiscount;

  @override
  State<CheckoutTotalCard> createState() => _CheckoutTotalCardState();
}

class _CheckoutTotalCardState extends State<CheckoutTotalCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      decoration: BoxDecoration(
        color: AppColors.searchChipBg,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(
          color: AppColors.homeNavActive.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              borderRadius: BorderRadius.circular(r.radiusLg),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(16),
                  vertical: r.rh(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Total Amount',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(14),
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          HGapPx(4),
                          Icon(
                            _expanded
                                ? LucideIcons.chevronUp
                                : LucideIcons.chevronDown,
                            size: r.sp(16),
                            color: AppColors.homeNavActive,
                          ),
                        ],
                      ),
                    ),
                    HGapPx(8),
                    Text(
                      CartFormatters.inr(widget.totalPayable),
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(20),
                        fontWeight: FontWeight.w800,
                        color: AppColors.homeNavActive,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_expanded) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), r.rh(14)),
              child: Column(
                children: [
                  Divider(
                    height: 1,
                    color: AppColors.homeNavActive.withValues(alpha: 0.12),
                  ),
                  VGapPx(12),
                  _AmountRow(
                    label: 'Item total',
                    value: CartFormatters.inr(widget.itemTotal),
                  ),
                  if (widget.deliveryFee > 0) ...[
                    VGapPx(8),
                    _AmountRow(
                      label: 'Delivery fee',
                      value: CartFormatters.inr(widget.deliveryFee),
                    ),
                  ],
                  VGapPx(8),
                  const _AmountRow(
                    label: 'Tax',
                    value: '—',
                    valueTooltip: 'Calculated at order placement',
                  ),
                  VGapPx(8),
                  const _AmountRow(
                    label: 'Platform fee',
                    value: '—',
                    valueTooltip: 'Calculated at order placement',
                  ),
                  VGapPx(4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Calculated at order placement',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  if (widget.couponDiscount > 0) ...[
                    VGapPx(8),
                    _AmountRow(
                      label: 'Coupon',
                      value: '-${CartFormatters.inr(widget.couponDiscount)}',
                      valueColor: AppColors.promoGreen,
                    ),
                  ],
                  if (widget.savings > 0) ...[
                    VGapPx(8),
                    _AmountRow(
                      label: 'You save',
                      value: CartFormatters.inr(widget.savings),
                      valueColor: AppColors.promoGreen,
                    ),
                  ],
                  VGapPx(10),
                  _AmountRow(
                    label: 'To pay',
                    value: CartFormatters.inr(widget.totalPayable),
                    emphasized: true,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasized = false,
    this.valueTooltip,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasized;
  final String? valueTooltip;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final style = GoogleFonts.figtree(
      fontSize: r.sp(emphasized ? 14 : 13),
      fontWeight: emphasized ? FontWeight.w800 : FontWeight.w500,
      color: AppColors.textSecondary,
    );

    Widget amount = Text(
      value,
      style: style.copyWith(
        fontWeight: FontWeight.w700,
        color:
            valueColor ??
            (emphasized ? AppColors.homeNavActive : AppColors.textPrimary),
      ),
    );
    if (valueTooltip != null) {
      amount = Tooltip(message: valueTooltip!, child: amount);
    }

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: style.copyWith(
              color: emphasized
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
            ),
          ),
        ),
        amount,
      ],
    );
  }
}

class CheckoutPaymentCard extends StatelessWidget {
  const CheckoutPaymentCard({
    super.key,
    required this.selectedMethod,
    this.onMethodSelected,
  });

  final CheckoutPaymentMethod selectedMethod;
  final ValueChanged<CheckoutPaymentMethod>? onMethodSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    const methods = checkoutSelectableMethods;

    return CheckoutCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              r.rw(16),
              r.rh(16),
              r.rw(16),
              r.rh(12),
            ),
            child: Text(
              'Payment method',
              style: GoogleFonts.figtree(
                fontSize: r.sp(15),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          ...methods.map((method) {
            final selected = selectedMethod == method;
            return Padding(
              padding: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), r.rh(10)),
              child: InkWell(
                onTap: onMethodSelected == null
                    ? null
                    : () => onMethodSelected!(method),
                borderRadius: BorderRadius.circular(r.radiusMd),
                child: Ink(
                  padding: EdgeInsets.all(r.rw(12)),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.navySoft : AppColors.surface,
                    borderRadius: BorderRadius.circular(r.radiusMd),
                    border: Border.all(
                      color: selected
                          ? AppColors.navy
                          : AppColors.border.withValues(alpha: 0.9),
                      width: selected ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PaymentRadio(selected: selected),
                      HGapPx(10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              method.optionTitle,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(13),
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            VGapPx(4),
                            Text(
                              method.optionHint,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(11),
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          Padding(
            padding: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), r.rh(14)),
            child: Row(
              children: [
                Icon(
                  LucideIcons.shieldCheck,
                  size: r.sp(13),
                  color: AppColors.textMuted,
                ),
                HGapPx(6),
                Expanded(
                  child: Text(
                    switch (selectedMethod) {
                      CheckoutPaymentMethod.cod =>
                        'Pay the shop in cash when your order arrives.',
                      CheckoutPaymentMethod.razorpay =>
                        'Pay now with Razorpay. The shop accepts next, then fulfills after capture.',
                      CheckoutPaymentMethod.upi =>
                        'UPI opens only after the shop accepts. Gloxal does not hold this payment.',
                    },
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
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

class _PaymentRadio extends StatelessWidget {
  const _PaymentRadio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: r.rw(18),
      height: r.rw(18),
      margin: EdgeInsets.only(top: r.rh(2)),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? AppColors.homeNavActive : AppColors.border,
          width: 2,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: r.rw(8),
                height: r.rw(8),
                decoration: const BoxDecoration(
                  color: AppColors.homeNavActive,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
    );
  }
}

class CheckoutBottomBar extends StatelessWidget {
  const CheckoutBottomBar({
    super.key,
    required this.totalPayable,
    required this.onProceed,
    required this.selectedMethod,
    this.isLoading = false,
    this.loadingLabel,
  });

  final int totalPayable;
  final VoidCallback onProceed;
  final CheckoutPaymentMethod selectedMethod;
  final bool isLoading;
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.screenPadding.left,
        r.rh(10),
        r.screenPadding.right,
        r.rh(10),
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
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Pay using',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  VGapPx(2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          selectedMethod.shortLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(14),
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      HGapPx(2),
                      Icon(
                        LucideIcons.chevronDown,
                        size: r.sp(14),
                        color: AppColors.textPrimary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            HGapPx(12),
            Flexible(
              flex: 2,
              child: FilledButton(
                onPressed: isLoading ? null : onProceed,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.homeNavActive.withValues(
                    alpha: 0.5,
                  ),
                  minimumSize: Size(r.rw(168), r.rh(48)),
                  padding: EdgeInsets.symmetric(horizontal: r.rw(18)),
                  shape: const StadiumBorder(),
                ),
                child: isLoading
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: r.rw(18),
                            height: r.rw(18),
                            child: const CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          ),
                          if (loadingLabel != null &&
                              loadingLabel!.isNotEmpty) ...[
                            HGapPx(8),
                            Flexible(
                              child: Text(
                                loadingLabel!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(13),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Place order  •  ${CartFormatters.inr(totalPayable)}',
                          maxLines: 1,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(15),
                            fontWeight: FontWeight.w700,
                          ),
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
