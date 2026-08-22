import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../home/presentation/vendor_shell_screen.dart';
import '../domain/payment_claim.dart';

class PaymentClaimedScreen extends StatelessWidget {
  const PaymentClaimedScreen({
    super.key,
    this.claim = PaymentClaim.preview,
    this.onPaymentReceived,
    this.onPaymentNotReceived,
  });

  final PaymentClaim claim;
  final VoidCallback? onPaymentReceived;
  final VoidCallback? onPaymentNotReceived;

  void _handlePaymentReceived(BuildContext context) {
    if (onPaymentReceived != null) {
      onPaymentReceived!();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => VendorShellScreen()),
      (_) => false,
    );
  }

  void _handlePaymentNotReceived(BuildContext context) {
    if (onPaymentNotReceived != null) {
      onPaymentNotReceived!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.vendorDark,
        body: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: r.screenInsets(top: r.rh(8), bottom: r.rh(18)),
                child: Center(
                  child: Text(
                    'PAYMENT CLAIMED',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.brandOrange,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(r.rw(28)),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: r.screenInsets(
                            top: r.rh(28),
                            bottom: r.rh(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _ClaimHeader(claim: claim),
                              VGapPx(28),
                              _OrderSummary(claim: claim),
                              VGapPx(20),
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: AppColors.border.withValues(alpha: 0.9),
                              ),
                              VGapPx(20),
                              _DeliveryAddress(address: claim.deliveryAddress),
                              VGapPx(22),
                              const _ConfirmMoneyNotice(),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: r.screenInsets(top: r.rh(8), bottom: r.rh(16)),
                        child: Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: r.buttonHeight,
                              child: ElevatedButton(
                                key: const Key('payment_received_button'),
                                onPressed: () =>
                                    _handlePaymentReceived(context),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.vendorDark,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      r.rw(14),
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'Payment Received – Proceed',
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(15),
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            VGapPx(4),
                            SizedBox(
                              width: double.infinity,
                              height: r.buttonHeight,
                              child: TextButton(
                                key: const Key('payment_not_received_button'),
                                onPressed: () =>
                                    _handlePaymentNotReceived(context),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.textSecondary,
                                  padding: EdgeInsets.zero,
                                ),
                                child: Text(
                                  'Payment Not Received',
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(15),
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _ClaimHeader extends StatelessWidget {
  const _ClaimHeader({required this.claim});

  final PaymentClaim claim;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                claim.headline,
                style: GoogleFonts.inter(
                  fontSize: r.sp(20),
                  fontWeight: FontWeight.w700,
                  color: AppColors.vendorDark,
                  height: 1.25,
                ),
              ),
            ),
            HGapPx(12),
            Text(
              claim.totalLabel,
              style: GoogleFonts.inter(
                fontSize: r.sp(22),
                fontWeight: FontWeight.w800,
                color: AppColors.vendorDark,
              ),
            ),
          ],
        ),
        VGapPx(8),
        Text(
          claim.orderMetaLabel,
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.claim});

  final PaymentClaim claim;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ORDER SUMMARY',
          style: GoogleFonts.inter(
            fontSize: r.sp(11),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: AppColors.textMuted,
          ),
        ),
        VGapPx(16),
        for (var i = 0; i < claim.items.length; i++) ...[
          if (i > 0) VGapPx(14),
          _SummaryRow(
            label: claim.items[i].displayName,
            value: claim.items[i].priceLabel,
            emphasize: true,
          ),
        ],
        VGapPx(14),
        _SummaryRow(
          label: 'Taxes & charges',
          value: claim.taxesLabel,
          emphasize: false,
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.emphasize,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = emphasize ? AppColors.vendorDark : AppColors.textSecondary;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: emphasize ? FontWeight.w600 : FontWeight.w500,
              color: color,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: r.sp(14),
            fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _DeliveryAddress extends StatelessWidget {
  const _DeliveryAddress({required this.address});

  final String address;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: r.rw(28),
          height: r.rw(28),
          decoration: BoxDecoration(
            color: const Color(0xFFFFE8DC),
            borderRadius: BorderRadius.circular(r.rw(8)),
          ),
          child: Center(
            child: Icon(
              Icons.storefront_rounded,
              size: r.sp(15),
              color: AppColors.brandOrange,
            ),
          ),
        ),
        HGapPx(10),
        Expanded(
          child: Text(
            address,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfirmMoneyNotice extends StatelessWidget {
  const _ConfirmMoneyNotice();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: r.rw(14), vertical: r.rh(14)),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(r.rw(12)),
      ),
      child: Text(
        "Check your PhonePe / GPay / Paytm app to confirm you've "
        'actually received the money before proceeding.',
        style: GoogleFonts.inter(
          fontSize: r.sp(13),
          fontWeight: FontWeight.w500,
          height: 1.45,
          color: const Color(0xFFB45309),
        ),
      ),
    );
  }
}
