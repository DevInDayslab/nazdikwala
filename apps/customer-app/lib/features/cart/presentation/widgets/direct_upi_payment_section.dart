import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../application/checkout_order_repository_provider.dart';
import '../../data/checkout_mock_data.dart';
import '../../data/checkout_order_models.dart';
import '../../data/direct_upi.dart';
import 'checkout_confirmation_widgets.dart';

class DirectUpiPaymentSection extends ConsumerStatefulWidget {
  const DirectUpiPaymentSection({
    super.key,
    required this.orderId,
    this.sellerId,
    this.onOrderUpdated,
  });

  final String orderId;
  final String? sellerId;
  final ValueChanged<CheckoutOrderDetail>? onOrderUpdated;

  @override
  ConsumerState<DirectUpiPaymentSection> createState() =>
      _DirectUpiPaymentSectionState();
}

class _DirectUpiPaymentSectionState
    extends ConsumerState<DirectUpiPaymentSection>
    with WidgetsBindingObserver {
  SellerTokenPaymentTab _paymentTab = SellerTokenPaymentTab.upi;
  CheckoutOrderDetail? _order;
  DirectUpiInstructions? _upi;
  bool _hasMarkedPaid = false;
  bool _isMarkingPaid = false;
  bool _returnedFromUpi = false;
  bool _launchedUpi = false;
  bool _upiLaunchFailed = false;
  String? _screenshotPath;
  String? _screenshotAssetId;
  String? _error;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_loadOrder);
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (ref.read(apiAvailabilityProvider).isUnreachable) return;
      _refreshOrder(silent: true);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(_refreshOrder(silent: true));
    if (_launchedUpi && !_hasMarkedPaid) {
      setState(() => _returnedFromUpi = true);
    }
  }

  Future<void> _loadOrder() async {
    try {
      final order = await ref
          .read(checkoutOrderRepositoryProvider)
          .getOrder(widget.orderId);
      if (!mounted) return;
      _applyOrder(order);
      if (order.isPaymentUnlocked) {
        await _loadUpi(order);
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _error = _message(error));
    }
  }

  Future<void> _refreshOrder({bool silent = false}) async {
    if (!AppConfig.useApi) return;
    try {
      final order = await ref
          .read(checkoutOrderRepositoryProvider)
          .getOrder(widget.orderId);
      if (!mounted) return;
      final wasLocked = _order?.isPaymentUnlocked ?? false;
      _applyOrder(order);
      if (order.isPaymentUnlocked && (!wasLocked || _upi == null)) {
        await _loadUpi(order);
      }
    } on Object catch (error) {
      if (!silent && mounted) {
        setState(() => _error = _message(error));
      }
    }
  }

  void _applyOrder(CheckoutOrderDetail order) {
    setState(() {
      _order = order;
      _hasMarkedPaid = order.hasMarkedPaid;
      _error = null;
    });
    widget.onOrderUpdated?.call(order);
  }

  Future<void> _loadUpi(CheckoutOrderDetail order) async {
    try {
      final upi = await ref
          .read(checkoutOrderRepositoryProvider)
          .getDirectUpiInstructions(order.id);
      if (!mounted) return;
      setState(() => _upi = upi);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _error = _message(error));
    }
  }

  String _message(Object error) {
    if (error is ApiException) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }

  Uri? _upiUri() {
    final instructions = _upi;
    if (instructions != null && instructions.deepLink.isNotEmpty) {
      return Uri.tryParse(instructions.deepLink);
    }
    final order = _order;
    final upiId = instructions?.upiId;
    if (order == null || upiId == null || upiId.isEmpty) return null;
    return buildUpiPayUri(
      vendorUpiId: upiId,
      vendorName: instructions?.vendorName ?? order.vendorName,
      amountMajor:
          instructions?.amount ?? amountMajorFromMinor(order.totalAmountMinor),
      orderNumber: instructions?.orderNumber ?? order.orderNumber,
    );
  }

  Future<void> _openUpiApp() async {
    if (_hasMarkedPaid) return;
    final uri = _upiUri();
    if (uri == null) {
      _showSnack('UPI link is not available yet');
      return;
    }

    try {
      final canLaunch = await canLaunchUrl(uri);
      final launched =
          canLaunch &&
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      setState(() {
        _launchedUpi = launched;
        _upiLaunchFailed = !launched;
        if (launched) _returnedFromUpi = false;
      });
      if (!launched) {
        _showSnack(
          'Could not open a UPI app. Copy the UPI ID and pay manually.',
        );
      }
    } on PlatformException {
      if (!mounted) return;
      setState(() => _upiLaunchFailed = true);
      _showSnack('Could not open a UPI app. Copy the UPI ID and pay manually.');
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _upiLaunchFailed = true);
      _showSnack(_message(error));
    }
  }

  Future<void> _pickScreenshot() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null) return;
    setState(() {
      _screenshotPath = file.path;
      _screenshotAssetId = null;
      _returnedFromUpi = true;
    });
  }

  Future<void> _markPaid() async {
    if (_isMarkingPaid || _hasMarkedPaid) return;
    final order = _order;
    if (order == null) return;
    if (!order.isPaymentUnlocked && !order.hasMarkedPaid) {
      _showSnack('Payment unlocks after the shop accepts this order');
      return;
    }

    setState(() => _isMarkingPaid = true);
    try {
      String? assetId = _screenshotAssetId;
      if (_screenshotPath != null && assetId == null) {
        final bytes = await File(_screenshotPath!).readAsBytes();
        final lower = _screenshotPath!.toLowerCase();
        final contentType = lower.endsWith('.png')
            ? 'image/png'
            : lower.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg';
        assetId = await ref
            .read(checkoutOrderRepositoryProvider)
            .uploadPaymentScreenshot(bytes: bytes, contentType: contentType);
        _screenshotAssetId = assetId;
      }

      await ref
          .read(checkoutOrderRepositoryProvider)
          .confirmCustomerPayment(
            orderId: widget.orderId,
            screenshotAssetId: assetId,
          );
      await _refreshOrder();
      if (!mounted) return;
      setState(() => _hasMarkedPaid = true);
      _showSnack('Seller will confirm your payment shortly');
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 409) {
        await _refreshOrder();
        if (!mounted) return;
        setState(() => _hasMarkedPaid = true);
        _showSnack('Payment is already marked for this order');
        return;
      }
      _showSnack(error.message);
    } on Object catch (error) {
      if (!mounted) return;
      _showSnack(_message(error));
    } finally {
      if (mounted) setState(() => _isMarkingPaid = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _copyUpi(String upiId) {
    Clipboard.setData(ClipboardData(text: upiId));
    _showSnack('UPI ID copied');
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    if (order == null && _error == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (order == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _error ?? 'Unable to load payment details',
          textAlign: TextAlign.center,
        ),
      );
    }

    final awaitingAcceptance = order.isAwaitingAcceptance;
    final paymentUnlocked = order.isPaymentUnlocked;
    final verificationPending =
        order.isPaymentVerificationPending ||
        (_hasMarkedPaid && !order.isVendorPaymentConfirmed);
    final showPayUi = paymentUnlocked && !_hasMarkedPaid;
    final showScreenshotPrompt =
        showPayUi && (_returnedFromUpi || _screenshotPath != null);
    final upiId = _upi?.upiId ?? '';
    final payableAmount = order.totalRupees;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConfirmationSectionTitle(title: _sectionTitle(order)),
        VGapPx(8),
        if (_error != null && paymentUnlocked) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.r.rw(16)),
            child: Text(
              _error!,
              style: TextStyle(
                color: AppColors.error,
                fontSize: context.r.sp(12),
              ),
            ),
          ),
          VGapPx(8),
        ],
        if (awaitingAcceptance)
          const ConfirmationWaitingCard(
            timestamp: '',
            sellerNotified: true,
            hideTimestamp: true,
            message:
                'Shop has 5 minutes to accept. Payment unlocks only after acceptance.',
          )
        else if (order.isRejected)
          const ConfirmationWaitingCard(
            timestamp: '',
            hideTimestamp: true,
            message: 'This shop declined the order. Payment was not collected.',
          )
        else if (order.isExpired)
          const ConfirmationWaitingCard(
            timestamp: '',
            hideTimestamp: true,
            message:
                'Request expired because the shop did not respond in time.',
          )
        else if (order.isCancelled && !order.isRejected && !order.isExpired)
          const ConfirmationWaitingCard(
            timestamp: '',
            hideTimestamp: true,
            message: 'This order was cancelled. Payment is not required.',
          )
        else if (order.isDisputed)
          const ConfirmationWaitingCard(
            timestamp: '',
            hideTimestamp: true,
            message:
                'Payment is disputed. Nazdikwala has not confirmed this as paid.',
          )
        else if (verificationPending)
          ConfirmationWaitingCard(
            timestamp: '',
            hideTimestamp: true,
            sellerNotified: true,
            message: order.isVendorPaymentConfirmed
                ? 'Shop confirmed payment received.'
                : 'Payment sent. Waiting for the shop to verify. This is not confirmed yet.',
          )
        else if (order.isVendorPaymentConfirmed || order.isFulfillmentActive)
          ConfirmationWaitingCard(
            timestamp: '',
            hideTimestamp: true,
            sellerNotified: true,
            message: _fulfillmentMessage(order),
          )
        else if (order.isCompleted)
          const ConfirmationWaitingCard(
            timestamp: '',
            hideTimestamp: true,
            sellerNotified: true,
            message: 'Order completed.',
          )
        else if (showPayUi) ...[
          ConfirmationTokenPaymentCard(
            selectedTab: _paymentTab,
            onTabSelected: (tab) => setState(() => _paymentTab = tab),
            upiId: upiId.isEmpty ? 'Waiting for shop UPI' : upiId,
            bankDetails: '',
            tokenAmount: payableAmount,
            qrUrl: _upi?.upiQrUrl,
            onCopyUpi: upiId.isEmpty ? () {} : () => _copyUpi(upiId),
            onOpenUpi: _openUpiApp,
            onMarkPaid: _isMarkingPaid ? null : _markPaid,
            hasMarkedPaid: _hasMarkedPaid,
            isMarkingPaid: _isMarkingPaid,
          ),
          if (_upiLaunchFailed) ...[
            VGapPx(8),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.r.rw(16)),
              child: Text(
                'No UPI app opened. You can copy the UPI ID and pay, then tap I Have Paid.',
                style: TextStyle(
                  fontSize: context.r.sp(12),
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
          if (showScreenshotPrompt) ...[
            VGapPx(12),
            _ScreenshotPromptCard(
              screenshotPath: _screenshotPath,
              onAttach: _pickScreenshot,
              onSkip: () => setState(() => _returnedFromUpi = false),
            ),
          ],
        ] else
          ConfirmationWaitingCard(
            timestamp: '',
            hideTimestamp: true,
            message: _fallbackMessage(order),
          ),
        if (showPayUi || verificationPending) ...[
          VGapPx(16),
          const ConfirmationSectionTitle(title: '4. Waiting for confirmation'),
          VGapPx(8),
          ConfirmationWaitingCard(
            timestamp: '',
            hideTimestamp: true,
            sellerNotified: verificationPending,
            message: verificationPending
                ? 'Seller notified of your payment. Verification is still pending.'
                : 'Waiting for seller confirmation',
          ),
        ],
      ],
    );
  }

  String _sectionTitle(CheckoutOrderDetail order) {
    if (order.isAwaitingAcceptance) return '3. Waiting for shop acceptance';
    if (order.isPaymentVerificationPending || _hasMarkedPaid) {
      return '3. Payment verification pending';
    }
    if (order.isVendorPaymentConfirmed || order.isFulfillmentActive) {
      return '3. Payment confirmed by shop';
    }
    if (order.isRejected) return '3. Shop declined';
    if (order.isCancelled) return '3. Order closed';
    if (order.isDisputed) return '3. Payment disputed';
    return '3. Pay seller via UPI';
  }

  String _fulfillmentMessage(CheckoutOrderDetail order) {
    return switch (order.orderStatus) {
      'PACKING' => 'Shop is packing your order.',
      'READY_FOR_PICKUP' => 'Order is ready for pickup.',
      'OUT_FOR_DELIVERY' => 'Order is out for delivery.',
      'DELIVERED' => 'Order delivered.',
      'COMPLETED' => 'Order completed.',
      _ => 'Shop confirmed payment. Fulfillment is in progress.',
    };
  }

  String _fallbackMessage(CheckoutOrderDetail order) {
    return 'Order status: ${order.orderStatus.replaceAll('_', ' ').toLowerCase()}';
  }
}

class _ScreenshotPromptCard extends StatelessWidget {
  const _ScreenshotPromptCard({
    required this.screenshotPath,
    required this.onAttach,
    required this.onSkip,
  });

  final String? screenshotPath;
  final VoidCallback onAttach;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Optional: attach UPI payment screenshot',
            style: TextStyle(fontSize: r.sp(14), fontWeight: FontWeight.w700),
          ),
          VGapPx(8),
          Text(
            screenshotPath == null
                ? 'Returned from UPI? Attach a screenshot so the shop can verify faster.'
                : 'Screenshot attached',
            style: TextStyle(
              fontSize: r.sp(12),
              color: AppColors.textSecondary,
            ),
          ),
          VGapPx(12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onAttach,
                  icon: Icon(LucideIcons.image, size: r.sp(16)),
                  label: Text(
                    screenshotPath == null ? 'Attach screenshot' : 'Change',
                  ),
                ),
              ),
              HGapPx(8),
              TextButton(onPressed: onSkip, child: const Text('Later')),
            ],
          ),
        ],
      ),
    );
  }
}
