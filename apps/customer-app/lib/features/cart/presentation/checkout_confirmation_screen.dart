import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../shops/data/shops_mock_data.dart';
import '../application/cart_provider.dart';
import '../application/checkout_delivery_provider.dart';
import '../application/checkout_order_repository_provider.dart';
import '../data/cart_models.dart';
import '../data/checkout_delivery_models.dart';
import '../data/checkout_mock_data.dart';
import '../data/checkout_order_models.dart';
import 'widgets/checkout_confirmation_widgets.dart';

class CheckoutConfirmationScreen extends ConsumerStatefulWidget {
  const CheckoutConfirmationScreen({
    super.key,
    required this.sellerId,
    this.orderId,
  });

  final String sellerId;
  final String? orderId;

  @override
  ConsumerState<CheckoutConfirmationScreen> createState() =>
      _CheckoutConfirmationScreenState();
}

class _CheckoutConfirmationScreenState
    extends ConsumerState<CheckoutConfirmationScreen>
    with WidgetsBindingObserver {
  SellerTokenPaymentTab _paymentTab = SellerTokenPaymentTab.upi;
  bool _hasMarkedPaid = false;
  bool _isMarkingPaid = false;
  bool _returnedFromUpi = false;
  String? _screenshotPath;
  String? _screenshotAssetId;
  CheckoutOrderDetail? _order;
  DirectUpiInstructions? _upi;
  String? _error;
  late final String _lockedAt;
  late final String _notifiedAt;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final now = DateTime.now();
    _lockedAt = formatClockTime(now);
    _notifiedAt = _lockedAt;
    if (AppConfig.useApi && widget.orderId != null) {
      Future.microtask(_loadOrder);
      _pollTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _refreshOrder(silent: true),
      );
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _order?.isPaymentUnlocked == true &&
        !_hasMarkedPaid) {
      setState(() => _returnedFromUpi = true);
    }
  }

  CartSellerGroup? _sellerGroup(CartState cart) {
    for (final group in cart.sellerGroups) {
      if (group.sellerId == widget.sellerId) {
        return group;
      }
    }
    return null;
  }

  Future<void> _loadOrder() async {
    final orderId = widget.orderId;
    if (orderId == null) return;
    try {
      final order =
          await ref.read(checkoutOrderRepositoryProvider).getOrder(orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _hasMarkedPaid = order.hasMarkedPaid;
        _error = null;
      });
      if (order.isPaymentUnlocked) {
        await _loadUpi(order.id);
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _error = _message(error));
    }
  }

  Future<void> _refreshOrder({bool silent = false}) async {
    final orderId = widget.orderId;
    if (orderId == null || !AppConfig.useApi) return;
    try {
      final order =
          await ref.read(checkoutOrderRepositoryProvider).getOrder(orderId);
      if (!mounted) return;
      final wasLocked = _order?.isPaymentUnlocked ?? false;
      setState(() {
        _order = order;
        _hasMarkedPaid = order.hasMarkedPaid;
      });
      if (order.isPaymentUnlocked && (!wasLocked || _upi == null)) {
        await _loadUpi(order.id);
      }
    } on Object catch (error) {
      if (!silent && mounted) {
        setState(() => _error = _message(error));
      }
    }
  }

  Future<void> _loadUpi(String orderId) async {
    try {
      final upi = await ref
          .read(checkoutOrderRepositoryProvider)
          .getDirectUpiInstructions(orderId);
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

  void _copyUpi(String upiId) {
    Clipboard.setData(ClipboardData(text: upiId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('UPI ID copied')),
    );
  }

  Future<void> _openUpiApp() async {
    final link = _upi?.deepLink;
    if (link == null || link.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('UPI link is not available yet')),
      );
      return;
    }
    final uri = Uri.parse(link);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open UPI app')),
      );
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

    if (!AppConfig.useApi || widget.orderId == null) {
      setState(() => _hasMarkedPaid = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seller will confirm your payment shortly')),
      );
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
            .uploadPaymentScreenshot(
              bytes: bytes,
              contentType: contentType,
            );
        _screenshotAssetId = assetId;
      }

      await ref.read(checkoutOrderRepositoryProvider).confirmCustomerPayment(
            orderId: widget.orderId!,
            screenshotAssetId: assetId,
          );
      await _refreshOrder();
      if (!mounted) return;
      setState(() => _hasMarkedPaid = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seller will confirm your payment shortly')),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_message(error))),
      );
    } finally {
      if (mounted) setState(() => _isMarkingPaid = false);
    }
  }

  String _formatAddress(OnboardingState profile) {
    final name = profile.fullName.isNotEmpty
        ? profile.fullName
        : 'Rahul Sharma';
    final street = profile.street.isNotEmpty
        ? profile.street.replaceAll(' Zone 2', '')
        : 'MP Nagar';
    final city = profile.city.isNotEmpty ? profile.city : 'Bhopal';
    final pincode = profile.pincode.isNotEmpty ? profile.pincode : '462011';

    return '$name, $street, $city, $pincode';
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final profile = ref.watch(onboardingProvider);
    final deliverySelection =
        watchCheckoutDeliverySelection(ref, widget.sellerId);
    final group = _sellerGroup(cart);
    final useApiOrder = AppConfig.useApi && widget.orderId != null;

    if (!useApiOrder && (group == null || group.items.isEmpty)) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              _ConfirmationHeader(onBack: () => context.pop()),
              const Expanded(
                child: Center(child: Text('Order details not found.')),
              ),
            ],
          ),
        ),
      );
    }

    if (useApiOrder && _order == null && _error == null) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              _ConfirmationHeader(onBack: () => context.pop()),
              const Expanded(
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          ),
        ),
      );
    }

    if (useApiOrder && _error != null && _order == null) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              _ConfirmationHeader(onBack: () => context.pop()),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final primaryItem = group?.items.first;
    final shop = ShopsMockData.shopById(widget.sellerId);
    final sellerName =
        _order?.vendorName ?? group?.sellerName ?? shop?.name ?? 'Shop';
    final upiId = _upi?.upiId ?? CheckoutMockData.sellerUpiId(widget.sellerId);
    final bankDetails = CheckoutMockData.sellerBankAccount(widget.sellerId);
    final deliveryConfig = group != null
        ? checkoutDeliveryConfigFor(group)
        : const CheckoutDeliveryConfig(
            supportsPickup: true,
            supportsDelivery: true,
            supportsFastDelivery: false,
            deliveryFee: 0,
            fastDeliverySurcharge: 0,
          );
    final resolvedSelection = resolveCheckoutDeliverySelection(
      selection: deliverySelection,
      config: deliveryConfig,
    );
    final deliveryFee = group != null
        ? checkoutDeliveryFee(group: group, selection: resolvedSelection)
        : 0;
    final payableAmount = _order?.totalRupees ??
        (group != null
            ? checkoutTotalPayable(group: group, selection: resolvedSelection)
            : 0);
    final deliveryLabel = checkoutDeliverySummaryLabel(
      selection: resolvedSelection,
      config: deliveryConfig,
    );
    final awaitingAcceptance = _order?.isAwaitingAcceptance ?? false;
    final paymentUnlocked = !useApiOrder || (_order?.isPaymentUnlocked ?? false);
    final showScreenshotPrompt =
        paymentUnlocked && !_hasMarkedPaid && _returnedFromUpi;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        child: Column(
          children: [
            _ConfirmationHeader(onBack: () => context.pop()),
            VGapPx(12),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  DealLockedBanner(
                    timestamp: _lockedAt,
                    paymentMarked: _hasMarkedPaid,
                    awaitingAcceptance: awaitingAcceptance,
                    orderNumber: _order?.orderNumber,
                  ),
                  VGapPx(12),
                  if (group != null)
                    ConfirmationProductCard(
                      group: group,
                      deliveryFee: deliveryFee,
                      totalPayable: payableAmount,
                    )
                  else
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.r.rw(16),
                      ),
                      child: Text(
                        'Order ${_order?.orderNumber ?? ''} • ₹$payableAmount',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  VGapPx(16),
                  const ConfirmationSectionTitle(title: '1. Delivery option'),
                  VGapPx(8),
                  ConfirmationDeliveryCard(
                    label: deliveryLabel,
                    isDelivery: resolvedSelection.isDelivery,
                    addressLine: resolvedSelection.isDelivery
                        ? _formatAddress(profile)
                        : null,
                  ),
                  VGapPx(16),
                  const ConfirmationSectionTitle(title: '2. Connect with seller'),
                  VGapPx(8),
                  ConfirmationConnectSellerCard(
                    sellerName: sellerName,
                    imageColor: shop?.imageColor ??
                        primaryItem?.imageColor ??
                        const Color(0xFF334155),
                    placeholderIcon: shop?.placeholderIcon ??
                        primaryItem?.placeholderIcon ??
                        LucideIcons.store,
                    imageUrl: shop?.imageUrl,
                    onChat: () => openShopChat(context, widget.sellerId),
                  ),
                  VGapPx(16),
                  ConfirmationSectionTitle(
                    title: awaitingAcceptance
                        ? '3. Waiting for shop acceptance'
                        : '3. Pay seller via UPI',
                  ),
                  VGapPx(8),
                  if (awaitingAcceptance)
                    ConfirmationWaitingCard(
                      timestamp: _notifiedAt,
                      sellerNotified: true,
                      message:
                          'Shop has 5 minutes to accept. Payment unlocks only after acceptance.',
                    )
                  else ...[
                    ConfirmationTokenPaymentCard(
                      selectedTab: _paymentTab,
                      onTabSelected: (tab) =>
                          setState(() => _paymentTab = tab),
                      upiId: upiId,
                      bankDetails: bankDetails,
                      tokenAmount: payableAmount,
                      onCopyUpi: () => _copyUpi(upiId),
                      onOpenUpi: paymentUnlocked ? _openUpiApp : null,
                      onMarkPaid: paymentUnlocked && !_isMarkingPaid
                          ? _markPaid
                          : null,
                      hasMarkedPaid: _hasMarkedPaid,
                      isMarkingPaid: _isMarkingPaid,
                    ),
                    if (showScreenshotPrompt) ...[
                      VGapPx(12),
                      _ScreenshotPromptCard(
                        screenshotPath: _screenshotPath,
                        onAttach: _pickScreenshot,
                        onSkip: () => setState(() => _returnedFromUpi = false),
                      ),
                    ],
                  ],
                  VGapPx(16),
                  const ConfirmationSectionTitle(
                    title: '4. Waiting for confirmation',
                  ),
                  VGapPx(8),
                  ConfirmationWaitingCard(
                    timestamp: _notifiedAt,
                    sellerNotified: _hasMarkedPaid,
                  ),
                  VGapPx(24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
            style: TextStyle(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w700,
            ),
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

class _ConfirmationHeader extends StatelessWidget {
  const _ConfirmationHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Padding(
      padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(4), r.rw(16), r.rh(4)),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(LucideIcons.arrowLeft, size: r.sp(20)),
          ),
          Text(
            'Order status',
            style: TextStyle(
              fontSize: r.sp(18),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
