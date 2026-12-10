import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/routing/routes.dart';
import 'package:go_router/go_router.dart';
import '../../orders/presentation/order_track_navigation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../../messages/data/messages_models.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../profile/application/profile_provider.dart';
import '../data/checkout_address_format.dart';
import '../../shops/data/shops_mock_data.dart';
import '../application/cart_provider.dart';
import '../application/checkout_delivery_provider.dart';
import '../application/checkout_order_repository_provider.dart';
import '../data/cart_formatters.dart';
import '../data/cart_models.dart';
import '../data/checkout_delivery_models.dart';
import '../data/checkout_mock_data.dart';
import '../data/checkout_order_models.dart';
import 'widgets/checkout_confirmation_widgets.dart';
import 'widgets/checkout_razorpay_pay_section.dart';
import 'widgets/direct_upi_payment_section.dart';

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
    extends ConsumerState<CheckoutConfirmationScreen> {
  SellerTokenPaymentTab _paymentTab = SellerTokenPaymentTab.upi;
  bool _hasMarkedPaid = false;
  CheckoutOrderDetail? _order;
  String? _loadError;
  Timer? _pollTimer;
  late final String _lockedAt;

  bool get _useApiOrder => AppConfig.useApi && widget.orderId != null;

  @override
  void initState() {
    super.initState();
    _lockedAt = formatClockTime(DateTime.now());
    if (_useApiOrder) {
      Future.microtask(_loadOrder);
      _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (ref.read(apiAvailabilityProvider).isUnreachable) return;
        _loadOrder(silent: true);
      });
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadOrder({bool silent = false}) async {
    final orderId = widget.orderId;
    if (orderId == null) return;
    try {
      final order = await ref
          .read(checkoutOrderRepositoryProvider)
          .getOrder(orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _hasMarkedPaid = order.hasMarkedPaid;
        _loadError = null;
      });
    } on Object catch (error) {
      if (silent || !mounted) return;
      setState(() {
        _loadError = error is ApiException
            ? error.message
            : error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Widget _paymentSection({required int payableAmount}) {
    if (!_useApiOrder) {
      final upiId = CheckoutMockData.sellerUpiId(widget.sellerId);
      final bankDetails = CheckoutMockData.sellerBankAccount(widget.sellerId);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ConfirmationSectionTitle(title: '3. Pay seller via UPI'),
          VGapPx(8),
          ConfirmationTokenPaymentCard(
            selectedTab: _paymentTab,
            onTabSelected: (tab) => setState(() => _paymentTab = tab),
            upiId: upiId,
            bankDetails: bankDetails,
            tokenAmount: payableAmount,
            onCopyUpi: () {},
            onOpenUpi: null,
            onMarkPaid: _hasMarkedPaid
                ? null
                : () => setState(() => _hasMarkedPaid = true),
            hasMarkedPaid: _hasMarkedPaid,
          ),
          VGapPx(16),
          const ConfirmationSectionTitle(title: '4. Waiting for confirmation'),
          VGapPx(8),
          ConfirmationWaitingCard(
            timestamp: _lockedAt,
            sellerNotified: _hasMarkedPaid,
          ),
        ],
      );
    }

    if (_order == null && _loadError == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: SizedBox(
          height: 180,
          child: SkeletonListBody(itemCount: 3, showAvatar: false),
        ),
      );
    }
    if (_order == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _loadError ?? 'Unable to load payment details',
          textAlign: TextAlign.center,
        ),
      );
    }

    final order = _order!;
    if (order.isDirectUpi) {
      return DirectUpiPaymentSection(
        orderId: widget.orderId!,
        sellerId: widget.sellerId,
        onOrderUpdated: (updated) {
          if (!mounted) return;
          setState(() {
            _order = updated;
            _hasMarkedPaid = updated.hasMarkedPaid;
          });
        },
      );
    }
    if (order.canPayRazorpay) {
      return CheckoutRazorpayPaySection(
        orderId: order.id,
        onPaid: () => _loadOrder(),
      );
    }
    if (order.isCod) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ConfirmationSectionTitle(title: '3. Cash on delivery'),
          VGapPx(8),
          ConfirmationWaitingCard(
            timestamp: '',
            hideTimestamp: true,
            message: order.isAwaitingAcceptance
                ? 'Shop has 5 minutes to accept. Pay in cash when the order arrives.'
                : 'Pay the shop in cash at delivery or pickup.',
          ),
        ],
      );
    }
    if (order.isRazorpay && order.hasMarkedPaid) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ConfirmationSectionTitle(title: '3. Payment captured'),
          VGapPx(8),
          ConfirmationWaitingCard(
            timestamp: '',
            hideTimestamp: true,
            sellerNotified: true,
            message: order.isAwaitingAcceptance
                ? 'Payment captured. Waiting for the shop to accept.'
                : 'Payment captured.',
          ),
        ],
      );
    }
    return ConfirmationWaitingCard(
      timestamp: '',
      hideTimestamp: true,
      message:
          'Order status: ${order.orderStatus.replaceAll('_', ' ').toLowerCase()}',
    );
  }

  CartSellerGroup? _sellerGroup(CartState cart) {
    for (final group in cart.sellerGroups) {
      if (group.sellerId == widget.sellerId) {
        return group;
      }
    }
    return null;
  }

  String _formatAddress() {
    return checkoutDeliveryAddressLine(
      addresses: ref.read(profileProvider).addresses,
      onboarding: ref.read(onboardingProvider),
    );
  }

  String? _closedMessage(CheckoutOrderDetail? order) {
    if (order == null) return null;
    if (order.isRejected) return 'Shop declined this order';
    if (order.isExpired) return 'Shop did not accept in time';
    if (order.isCancelled) return 'This order was cancelled';
    if (order.isDisputed) return 'Payment is disputed';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    ref.watch(onboardingProvider.select((state) => state.isAuthenticated));
    ref.watch(profileAddressesProvider);
    final deliverySelection = watchCheckoutDeliverySelection(
      ref,
      widget.sellerId,
    );
    final group = _sellerGroup(cart);

    if (!_useApiOrder && (group == null || group.items.isEmpty)) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              _ConfirmationHeader(onBack: () => popOrGoHome(context)),
              const Expanded(
                child: Center(child: Text('Order details not found.')),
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
    final fulfillmentAsync = ref.watch(
      checkoutVendorFulfillmentProvider(widget.sellerId),
    );
    final vendorFulfillment = fulfillmentAsync.value;
    final deliveryConfig = group != null
        ? checkoutDeliveryConfigFor(group, vendorFulfillment: vendorFulfillment)
        : const CheckoutDeliveryConfig(
            supportsPickup: true,
            supportsDelivery: false,
            supportsFastDelivery: false,
            deliveryFee: 0,
            fastDeliverySurcharge: 0,
          );
    final resolvedSelection = resolveCheckoutDeliverySelection(
      selection: deliverySelection,
      config: deliveryConfig,
    );
    final deliveryFee = group != null
        ? checkoutDeliveryFee(
            group: group,
            selection: resolvedSelection,
            vendorFulfillment: vendorFulfillment,
          )
        : 0;
    final payableAmount =
        _order?.totalRupees ??
        (group != null
            ? checkoutTotalPayable(
                group: group,
                selection: resolvedSelection,
                vendorFulfillment: vendorFulfillment,
              )
            : 0);
    final deliveryLabel = checkoutDeliverySummaryLabel(
      selection: resolvedSelection,
      config: deliveryConfig,
    );
    final awaitingAcceptance = _order?.isAwaitingAcceptance ?? _useApiOrder;
    final verificationPending =
        _order?.isPaymentVerificationPending ?? _hasMarkedPaid;
    final paymentConfirmed = _order?.isVendorPaymentConfirmed ?? false;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        child: Column(
          children: [
            _ConfirmationHeader(onBack: () => popOrGoHome(context)),
            VGapPx(12),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  VGapPx(8),
                  DealLockedBanner(
                    timestamp: _lockedAt,
                    paymentMarked: _hasMarkedPaid,
                    awaitingAcceptance: awaitingAcceptance,
                    verificationPending: verificationPending,
                    paymentConfirmed: paymentConfirmed,
                    closedMessage: _closedMessage(_order),
                    orderNumber: _order?.orderNumber,
                    expiresAt: _order?.expiresAt,
                  ),
                  VGapPx(20),
                  if (group != null)
                    ConfirmationProductCard(
                      group: group,
                      deliveryFee: deliveryFee,
                      totalPayable: payableAmount,
                    )
                  else if (_order != null)
                    _OrderSummaryFallback(order: _order!),
                  VGapPx(16),
                  const ConfirmationSectionTitle(title: '1. Delivery option'),
                  VGapPx(8),
                  ConfirmationDeliveryCard(
                    label: deliveryLabel,
                    isDelivery: resolvedSelection.isDelivery,
                    addressLine: resolvedSelection.isDelivery
                        ? _formatAddress()
                        : null,
                  ),
                  VGapPx(16),
                  const ConfirmationSectionTitle(
                    title: '2. Connect with seller',
                  ),
                  VGapPx(8),
                  ConfirmationConnectSellerCard(
                    sellerName: sellerName,
                    imageColor:
                        shop?.imageColor ??
                        primaryItem?.imageColor ??
                        const Color(0xFF334155),
                    placeholderIcon:
                        shop?.placeholderIcon ??
                        primaryItem?.placeholderIcon ??
                        LucideIcons.store,
                    imageUrl: shop?.imageUrl,
                    onChat: () => openShopChat(
                      context,
                      widget.sellerId,
                      launchHint: ShopChatLaunchHint(
                        shopId: widget.sellerId,
                        title: sellerName,
                        imageUrl: shop?.imageUrl,
                      ),
                    ),
                  ),
                  VGapPx(16),
                  _paymentSection(payableAmount: payableAmount),
                  VGapPx(20),
                  ConfirmationActions(
                    onTrackOrder: widget.orderId == null
                        ? null
                        : () => openOrderTrack(context, widget.orderId!),
                    onContinueShopping: () => context.go(AppRoutes.home),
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

class _OrderSummaryFallback extends StatelessWidget {
  const _OrderSummaryFallback({required this.order});

  final CheckoutOrderDetail order;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final itemLine = order.items.isEmpty
        ? 'Order ${order.orderNumber}'
        : order.items
              .map((item) => '${item.quantity}x ${item.name}')
              .join(', ');
    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              itemLine,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            CartFormatters.inr(order.totalRupees),
            style: const TextStyle(fontWeight: FontWeight.w800),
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
      padding: r.headerPadding(bottom: 4),
      child: Row(children: [AppBackButton(onPressed: onBack)]),
    );
  }
}
