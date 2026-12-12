import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/cart_formatters.dart';
import '../../data/cart_models.dart';
import '../../data/checkout_mock_data.dart';

class DealLockedBanner extends StatefulWidget {
  const DealLockedBanner({
    super.key,
    required this.timestamp,
    this.paymentMarked = false,
    this.awaitingAcceptance = false,
    this.verificationPending = false,
    this.paymentConfirmed = false,
    this.closedMessage,
    this.orderNumber,
    this.expiresAt,
  });

  final String timestamp;
  final bool paymentMarked;
  final bool awaitingAcceptance;
  final bool verificationPending;
  final bool paymentConfirmed;
  final String? closedMessage;
  final String? orderNumber;
  final DateTime? expiresAt;

  @override
  State<DealLockedBanner> createState() => _DealLockedBannerState();
}

class _DealLockedBannerState extends State<DealLockedBanner> {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _expired = false;

  bool get _shouldCountDown =>
      widget.awaitingAcceptance && widget.expiresAt != null;

  @override
  void initState() {
    super.initState();
    _syncRemaining();
    _startTimer();
  }

  @override
  void didUpdateWidget(DealLockedBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expiresAt != widget.expiresAt ||
        oldWidget.awaitingAcceptance != widget.awaitingAcceptance) {
      _syncRemaining();
      _startTimer();
    }
  }

  void _syncRemaining() {
    if (!_shouldCountDown) {
      _expired = false;
      _remaining = Duration.zero;
      return;
    }
    final remaining = widget.expiresAt!.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      _expired = true;
      _remaining = Duration.zero;
    } else {
      _expired = false;
      _remaining = remaining;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (!_shouldCountDown || _expired) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final remaining = widget.expiresAt!.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        _timer?.cancel();
        setState(() {
          _expired = true;
          _remaining = Duration.zero;
        });
        return;
      }
      setState(() => _remaining = remaining);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _timerLabel {
    final minutes = _remaining.inMinutes;
    final seconds = _remaining.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final suffix = widget.orderNumber != null ? ' • ${widget.orderNumber}' : '';
    final title = widget.closedMessage != null
        ? 'Order update'
        : widget.paymentConfirmed
        ? 'Payment confirmed'
        : widget.verificationPending || widget.paymentMarked
        ? 'Payment verification pending'
        : widget.awaitingAcceptance
        ? 'Request sent'
        : 'Deal Secured';
    final waitingCopy = _expired
        ? 'Order expired$suffix'
        : widget.expiresAt == null
        ? 'Waiting for shop to accept (5 min)$suffix'
        : 'Waiting for shop to accept ($_timerLabel)$suffix';
    final subtitle =
        widget.closedMessage ??
        (widget.paymentConfirmed
            ? 'Shop confirmed your UPI payment$suffix'
            : widget.verificationPending || widget.paymentMarked
            ? 'Waiting for the shop to verify payment$suffix'
            : widget.awaitingAcceptance
            ? waitingCopy
            : 'Pay only after the shop accepts$suffix');

    final isClosed = widget.closedMessage != null;
    final isPending =
        !isClosed &&
        !widget.paymentConfirmed &&
        (widget.verificationPending || widget.paymentMarked);
    final accent = isClosed
        ? AppColors.error
        : isPending
        ? AppColors.warning
        : AppColors.success;
    final background = isClosed
        ? AppColors.error.withValues(alpha: 0.08)
        : isPending
        ? AppColors.warningBg
        : AppColors.successBg;
    final icon = isClosed
        ? LucideIcons.circleAlert
        : isPending
        ? LucideIcons.clock
        : LucideIcons.circleCheck;

    final iconSize = r.rw(76);

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(4), bottom: 0),
      child: Column(
        children: [
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
              border: Border.all(
                color: accent.withValues(alpha: 0.25),
                width: 6,
              ),
            ),
            child: Icon(icon, size: r.sp(36), color: accent),
          ),
          VGapPx(14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: r.sp(22),
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          VGapPx(6),
          Text(
            subtitle.replaceAll(suffix, ''),
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
          if (widget.orderNumber != null) ...[
            VGapPx(14),
            _OrderNumberPill(orderNumber: widget.orderNumber!),
          ],
          if (widget.timestamp.isNotEmpty) ...[
            VGapPx(6),
            Text(
              widget.timestamp,
              style: GoogleFonts.figtree(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderNumberPill extends StatelessWidget {
  const _OrderNumberPill({required this.orderNumber});

  final String orderNumber;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.navySoft,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          Clipboard.setData(ClipboardData(text: orderNumber));
          ScaffoldMessenger.maybeOf(
            context,
          )?.showSnackBar(const SnackBar(content: Text('Order number copied')));
        },
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Order #$orderNumber',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              HGapPx(8),
              Icon(LucideIcons.copy, size: r.sp(14), color: AppColors.navy),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Track Order" (primary) and "Continue Shopping" (secondary) actions.
class ConfirmationActions extends StatelessWidget {
  const ConfirmationActions({
    super.key,
    required this.onContinueShopping,
    this.onTrackOrder,
  });

  final VoidCallback? onTrackOrder;
  final VoidCallback onContinueShopping;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final label = GoogleFonts.figtree(
      fontSize: r.sp(15),
      fontWeight: FontWeight.w700,
    );
    final size = Size.fromHeight(r.rh(50));

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        children: [
          if (onTrackOrder != null) ...[
            FilledButton(
              key: const Key('confirmation-track-order'),
              onPressed: onTrackOrder,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
                minimumSize: size,
                shape: const StadiumBorder(),
                textStyle: label,
              ),
              child: const Text('Track Order'),
            ),
            VGapPx(10),
          ],
          OutlinedButton(
            onPressed: onContinueShopping,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.navy,
              minimumSize: size,
              shape: const StadiumBorder(),
              side: BorderSide(color: AppColors.navy.withValues(alpha: 0.3)),
              textStyle: label,
            ),
            child: const Text('Continue Shopping'),
          ),
        ],
      ),
    );
  }
}

class ConfirmationProductCard extends StatelessWidget {
  const ConfirmationProductCard({
    super.key,
    required this.group,
    this.deliveryFee = 0,
    required this.totalPayable,
  });

  final CartSellerGroup group;
  final int deliveryFee;
  final int totalPayable;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final primaryItem = group.items.first;
    final extraItemCount = group.itemCount - primaryItem.quantity;
    final imageSize = r.rw(56);

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeCardImage(
                width: imageSize,
                height: imageSize,
                imageColor: primaryItem.imageColor,
                placeholderIcon: primaryItem.placeholderIcon,
                imageUrl: primaryItem.imageUrl,
                borderRadius: BorderRadius.circular(r.radiusMd),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      primaryItem.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      'Sold by ${group.sellerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (extraItemCount > 0) ...[
                      VGapPx(2),
                      Text(
                        '+$extraItemCount more ${extraItemCount == 1 ? 'item' : 'items'}',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w600,
                          color: AppColors.homeNavActive,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (group.totalSavings > 0) ...[
            VGapPx(12),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(10),
                vertical: r.rh(8),
              ),
              decoration: BoxDecoration(
                color: AppColors.promoGreenBg,
                borderRadius: BorderRadius.circular(r.radiusSm),
              ),
              child: Text(
                'Total savings ${CartFormatters.inr(group.totalSavings)}',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w600,
                  color: AppColors.promoGreen,
                ),
              ),
            ),
          ],
          VGapPx(14),
          Divider(color: AppColors.border.withValues(alpha: 0.9), height: 1),
          VGapPx(12),
          _PayRow(
            label: 'Item total',
            value: CartFormatters.inr(group.itemTotal),
          ),
          if (deliveryFee > 0) ...[
            VGapPx(8),
            _PayRow(
              label: 'Delivery fee',
              value: CartFormatters.inr(deliveryFee),
            ),
          ],
          VGapPx(10),
          Row(
            children: [
              Text(
                'You Pay to Seller',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                CartFormatters.inr(totalPayable),
                style: GoogleFonts.figtree(
                  fontSize: r.sp(16),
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

class _PayRow extends StatelessWidget {
  const _PayRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Text(
          label,
          style: GoogleFonts.figtree(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: GoogleFonts.figtree(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class ConfirmationSectionTitle extends StatelessWidget {
  const ConfirmationSectionTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Text(
        title,
        style: GoogleFonts.figtree(
          fontSize: r.sp(12),
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class ConfirmationDeliveryCard extends StatelessWidget {
  const ConfirmationDeliveryCard({
    super.key,
    required this.label,
    this.addressLine,
    this.isDelivery = false,
  });

  final String label;
  final String? addressLine;
  final bool isDelivery;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.symmetric(horizontal: r.rw(14), vertical: r.rh(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.homeNavActive, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isDelivery ? LucideIcons.truck : LucideIcons.store,
            size: r.sp(18),
            color: AppColors.homeNavActive,
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (isDelivery && addressLine != null) ...[
                  VGapPx(6),
                  Text(
                    addressLine!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                      height: 1.4,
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

class ConfirmationConnectSellerCard extends StatelessWidget {
  const ConfirmationConnectSellerCard({
    super.key,
    required this.sellerName,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
    required this.onChat,
  });

  final String sellerName;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(44);

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          HomeCardImage(
            width: avatarSize,
            height: avatarSize,
            imageColor: imageColor,
            placeholderIcon: placeholderIcon,
            imageUrl: imageUrl,
            borderRadius: BorderRadius.circular(avatarSize / 2),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sellerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(2),
                Text(
                  'Typically replies in 5 mins',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          HGapPx(8),
          FilledButton.icon(
            onPressed: onChat,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.homeNavActive,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(14),
                vertical: r.rh(10),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(r.radiusLg),
              ),
            ),
            icon: Icon(LucideIcons.messageCircle, size: r.sp(14)),
            label: Text(
              'Chat',
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ConfirmationTokenPaymentCard extends StatelessWidget {
  const ConfirmationTokenPaymentCard({
    super.key,
    required this.selectedTab,
    required this.onTabSelected,
    required this.upiId,
    required this.bankDetails,
    required this.tokenAmount,
    required this.onCopyUpi,
    this.onMarkPaid,
    this.onOpenUpi,
    this.hasMarkedPaid = false,
    this.isMarkingPaid = false,
    this.qrUrl,
  });

  final SellerTokenPaymentTab selectedTab;
  final ValueChanged<SellerTokenPaymentTab> onTabSelected;
  final String upiId;
  final String bankDetails;
  final int tokenAmount;
  final VoidCallback onCopyUpi;
  final VoidCallback? onMarkPaid;
  final VoidCallback? onOpenUpi;
  final bool hasMarkedPaid;
  final bool isMarkingPaid;
  final String? qrUrl;

  bool get _hasSellerQr => qrUrl != null && qrUrl!.trim().isNotEmpty;

  SellerTokenPaymentTab get _effectiveTab {
    return switch (selectedTab) {
      SellerTokenPaymentTab.qrCode when !_hasSellerQr =>
        SellerTokenPaymentTab.upi,
      SellerTokenPaymentTab.bankTransfer when bankDetails.isEmpty =>
        SellerTokenPaymentTab.upi,
      _ => selectedTab,
    };
  }

  bool get _showPaymentTabs => _hasSellerQr || bankDetails.isNotEmpty;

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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_showPaymentTabs)
            Row(
              children: [
                _PaymentTab(
                  label: 'UPI',
                  selected: _effectiveTab == SellerTokenPaymentTab.upi,
                  onTap: () => onTabSelected(SellerTokenPaymentTab.upi),
                ),
                if (_hasSellerQr)
                  _PaymentTab(
                    label: 'QR Code',
                    selected: _effectiveTab == SellerTokenPaymentTab.qrCode,
                    onTap: () => onTabSelected(SellerTokenPaymentTab.qrCode),
                  ),
                if (bankDetails.isNotEmpty)
                  _PaymentTab(
                    label: 'Bank Transfer',
                    selected:
                        _effectiveTab == SellerTokenPaymentTab.bankTransfer,
                    onTap: () =>
                        onTabSelected(SellerTokenPaymentTab.bankTransfer),
                  ),
              ],
            ),
          if (_showPaymentTabs) VGapPx(14),
          _buildTabContent(context, _effectiveTab),
          VGapPx(14),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(12),
              vertical: r.rh(10),
            ),
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(r.radiusMd),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  LucideIcons.triangleAlert,
                  size: r.sp(16),
                  color: AppColors.warning,
                ),
                HGapPx(8),
                Expanded(
                  child: Text(
                    'Payment goes directly to the seller. Gloxal does not hold this payment.',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          VGapPx(14),
          if (!hasMarkedPaid && onOpenUpi != null) ...[
            OutlinedButton.icon(
              onPressed: onOpenUpi,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.homeNavActive,
                minimumSize: Size(double.infinity, r.rh(46)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.radiusLg),
                ),
              ),
              icon: Icon(LucideIcons.smartphone, size: r.sp(16)),
              label: Text(
                'Pay with UPI app',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            VGapPx(10),
          ],
          if (!hasMarkedPaid)
            FilledButton.icon(
              onPressed: isMarkingPaid ? null : onMarkPaid,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.homeNavActive,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.homeNavActive.withValues(
                  alpha: 0.45,
                ),
                minimumSize: Size(double.infinity, r.rh(50)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.radiusLg),
                ),
              ),
              icon: Icon(LucideIcons.lock, size: r.sp(16)),
              label: Text(
                isMarkingPaid
                    ? 'Submitting...'
                    : 'I Have Paid ${CartFormatters.inr(tokenAmount)}',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTabContent(BuildContext context, SellerTokenPaymentTab tab) {
    final r = context.r;

    return switch (tab) {
      SellerTokenPaymentTab.upi => Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: r.rw(12), vertical: r.rh(12)),
        decoration: BoxDecoration(
          color: AppColors.homeBg,
          borderRadius: BorderRadius.circular(r.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'UPI ID',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  VGapPx(4),
                  Text(
                    upiId,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: onCopyUpi,
              icon: Icon(LucideIcons.copy, size: r.sp(14)),
              label: Text(
                'Copy',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.homeNavActive,
              ),
            ),
          ],
        ),
      ),
      SellerTokenPaymentTab.qrCode => Container(
        width: double.infinity,
        padding: EdgeInsets.all(r.rw(16)),
        decoration: BoxDecoration(
          color: AppColors.homeBg,
          borderRadius: BorderRadius.circular(r.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Container(
              width: r.rw(120),
              height: r.rw(120),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(r.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.network(qrUrl!, fit: BoxFit.cover),
            ),
            VGapPx(10),
            Text(
              'Scan seller QR to pay token',
              style: GoogleFonts.figtree(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
      SellerTokenPaymentTab.bankTransfer => Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: r.rw(12), vertical: r.rh(12)),
        decoration: BoxDecoration(
          color: AppColors.homeBg,
          borderRadius: BorderRadius.circular(r.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          bankDetails,
          style: GoogleFonts.figtree(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            height: 1.45,
          ),
        ),
      ),
    };
  }
}

class _PaymentTab extends StatelessWidget {
  const _PaymentTab({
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

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.homeNavActive : AppColors.textMuted,
              ),
            ),
            VGapPx(8),
            Container(
              height: 2,
              decoration: BoxDecoration(
                color: selected ? AppColors.homeNavActive : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ConfirmationWaitingCard extends StatelessWidget {
  const ConfirmationWaitingCard({
    super.key,
    required this.timestamp,
    this.sellerNotified = true,
    this.message,
    this.hideTimestamp = false,
  });

  final String timestamp;
  final bool sellerNotified;
  final String? message;
  final bool hideTimestamp;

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
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message ??
                  (sellerNotified
                      ? 'Seller notified of your payment'
                      : 'Waiting for seller confirmation'),
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          if (!hideTimestamp)
            Text(
              timestamp,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: AppColors.brandOrange,
              ),
            ),
        ],
      ),
    );
  }
}
