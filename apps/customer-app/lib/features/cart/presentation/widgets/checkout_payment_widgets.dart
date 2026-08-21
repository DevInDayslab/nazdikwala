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
  });

  final int itemTotal;
  final int deliveryFee;
  final int totalPayable;
  final int savings;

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
                              style: GoogleFonts.inter(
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
                      style: GoogleFonts.inter(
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
              padding: EdgeInsets.fromLTRB(
                r.rw(16),
                0,
                r.rw(16),
                r.rh(14),
              ),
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
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final style = GoogleFonts.inter(
      fontSize: r.sp(emphasized ? 14 : 13),
      fontWeight: emphasized ? FontWeight.w800 : FontWeight.w500,
      color: AppColors.textSecondary,
    );

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: style.copyWith(
              color: emphasized ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: style.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor ??
                (emphasized ? AppColors.homeNavActive : AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}

class CheckoutPaymentCard extends StatefulWidget {
  const CheckoutPaymentCard({
    super.key,
    required this.selectedMethod,
    required this.onMethodSelected,
  });

  final CheckoutPaymentMethod selectedMethod;
  final ValueChanged<CheckoutPaymentMethod> onMethodSelected;

  @override
  State<CheckoutPaymentCard> createState() => _CheckoutPaymentCardState();
}

class _CheckoutPaymentCardState extends State<CheckoutPaymentCard> {
  late CheckoutPaymentMethod? _expandedMethod;

  @override
  void initState() {
    super.initState();
    _expandedMethod = widget.selectedMethod;
  }

  void _toggle(CheckoutPaymentMethod method) {
    setState(() {
      if (_expandedMethod == method) {
        _expandedMethod = null;
      } else {
        _expandedMethod = method;
        widget.onMethodSelected(method);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    const methods = CheckoutPaymentMethod.values;

    return CheckoutCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < methods.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                color: AppColors.border.withValues(alpha: 0.8),
              ),
            _PaymentAccordionTile(
              method: methods[i],
              selected: widget.selectedMethod == methods[i],
              expanded: _expandedMethod == methods[i],
              onHeaderTap: () => _toggle(methods[i]),
              onSelect: () => widget.onMethodSelected(methods[i]),
            ),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(
              r.rw(16),
              r.rh(12),
              r.rw(16),
              r.rh(14),
            ),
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
                    'Payments are processed securely by Razorpay',
                    style: GoogleFonts.inter(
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

class _PaymentAccordionTile extends StatelessWidget {
  const _PaymentAccordionTile({
    required this.method,
    required this.selected,
    required this.expanded,
    required this.onHeaderTap,
    required this.onSelect,
  });

  final CheckoutPaymentMethod method;
  final bool selected;
  final bool expanded;
  final VoidCallback onHeaderTap;
  final VoidCallback onSelect;

  IconData get _icon => switch (method) {
        CheckoutPaymentMethod.upi => LucideIcons.smartphone,
        CheckoutPaymentMethod.cards => LucideIcons.creditCard,
        CheckoutPaymentMethod.netbanking => LucideIcons.landmark,
      };

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onHeaderTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(16),
                r.rh(14),
                r.rw(16),
                expanded ? r.rh(8) : r.rh(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: r.rw(36),
                    height: r.rw(36),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.homeNavActive.withValues(alpha: 0.1)
                          : AppColors.homeBg,
                      borderRadius: BorderRadius.circular(r.radiusSm),
                    ),
                    child: Icon(
                      _icon,
                      size: r.sp(16),
                      color: selected
                          ? AppColors.homeNavActive
                          : AppColors.textSecondary,
                    ),
                  ),
                  HGapPx(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          method.label,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(14),
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        VGapPx(3),
                        Text(
                          method.subtitle,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                            height: 1.3,
                          ),
                        ),
                        if (method == CheckoutPaymentMethod.upi) ...[
                          VGapPx(4),
                          Text(
                            'Recommended',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(12),
                              fontWeight: FontWeight.w700,
                              color: AppColors.promoGreen,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  HGapPx(8),
                  Icon(
                    expanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                    size: r.sp(18),
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (expanded)
          Padding(
            padding: EdgeInsets.fromLTRB(
              r.rw(16),
              0,
              r.rw(16),
              r.rh(14),
            ),
            child: _PaymentExpandedBody(
              method: method,
              selected: selected,
              onSelect: onSelect,
            ),
          ),
      ],
    );
  }
}

class _PaymentExpandedBody extends StatelessWidget {
  const _PaymentExpandedBody({
    required this.method,
    required this.selected,
    required this.onSelect,
  });

  final CheckoutPaymentMethod method;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Ink(
          padding: EdgeInsets.all(r.rw(12)),
          decoration: BoxDecoration(
            color: AppColors.homeBg,
            borderRadius: BorderRadius.circular(r.radiusMd),
            border: Border.all(
              color: selected
                  ? AppColors.homeNavActive
                  : AppColors.border.withValues(alpha: 0.9),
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
                      style: GoogleFonts.inter(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      method.optionHint,
                      style: GoogleFonts.inter(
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
  });

  final int totalPayable;
  final VoidCallback onProceed;
  final CheckoutPaymentMethod selectedMethod;
  final bool isLoading;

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
                    style: GoogleFonts.inter(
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
                          style: GoogleFonts.inter(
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
            FilledButton(
              onPressed: isLoading ? null : onProceed,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.homeNavActive,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    AppColors.homeNavActive.withValues(alpha: 0.5),
                minimumSize: Size(r.rw(168), r.rh(48)),
                padding: EdgeInsets.symmetric(horizontal: r.rw(18)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.radiusLg),
                ),
              ),
              child: isLoading
                  ? SizedBox(
                      width: r.rw(22),
                      height: r.rw(22),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Pay ${CartFormatters.inr(totalPayable)}',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
