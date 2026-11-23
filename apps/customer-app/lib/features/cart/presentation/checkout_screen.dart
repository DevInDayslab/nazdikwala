import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../../auth/application/session_guard.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../orders/application/orders_provider.dart';
import '../../orders/presentation/order_detail_navigation.dart';
import '../../profile/application/profile_provider.dart';
import '../../profile/data/profile_models.dart';
import '../application/cart_provider.dart';
import '../application/checkout_delivery_provider.dart';
import '../application/checkout_place_order_task.dart';
import '../application/optimistic_order_from_cart.dart';
import '../application/pending_place_order_provider.dart';
import '../data/cart_models.dart';
import '../data/checkout_address_format.dart';
import '../data/checkout_constants.dart';
import '../data/checkout_delivery_models.dart';
import 'checkout_navigation.dart';
import 'widgets/cart_widgets.dart';
import '../../shops/presentation/widgets/shop_busy_notice.dart';
import 'widgets/checkout_payment_widgets.dart';
import 'widgets/checkout_widgets.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, required this.sellerId});

  final String sellerId;

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  CheckoutPaymentMethod _paymentMethod = CheckoutPaymentMethod.upi;
  bool _isProceeding = false;
  String? _placeOrderStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileProvider.notifier).refreshAddresses();
      if (AppConfig.useApi) {
        unawaited(_prewarmCheckoutCartSync());
      }
    });
  }

  Future<void> _prewarmCheckoutCartSync() async {
    if (!ref.read(onboardingProvider).isAuthenticated) {
      return;
    }
    try {
      await ref
          .read(cartProvider.notifier)
          .syncSellerCartIfNeeded(widget.sellerId);
    } on Object {
      // Place order retries sync if prewarm failed.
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

  SavedAddress? _selectedAddress() {
    return selectedCheckoutAddress(ref.read(profileProvider).addresses);
  }

  String _formatAddress() {
    return checkoutDeliveryAddressLine(
      addresses: ref.read(profileProvider).addresses,
      onboarding: ref.read(onboardingProvider),
    );
  }

  Future<void> _openSavedAddresses() {
    return context.push(AppRoutes.profileAddresses);
  }

  void _syncDeliverySelectionIfNeeded(
    CheckoutDeliveryConfig config,
    CheckoutDeliverySelection selection,
  ) {
    final resolved = resolveCheckoutDeliverySelection(
      selection: selection,
      config: config,
    );
    if (resolved.mode != selection.mode ||
        resolved.fastDeliveryEnabled != selection.fastDeliveryEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final notifier = checkoutDeliveryNotifier(ref, widget.sellerId);
        notifier.setMode(resolved.mode);
        notifier.setFastDelivery(resolved.fastDeliveryEnabled);
      });
    }
  }

  String _fulfillmentType(CheckoutDeliverySelection selection) {
    return selection.isDelivery ? 'VENDOR_DELIVERY' : 'SELF_PICKUP';
  }

  String _paymentMode() => _paymentMethod.apiValue;

  void _showMessage(String message) {
    final messengerContext = rootNavigatorKey.currentContext ?? context;
    if (!messengerContext.mounted) return;
    ScaffoldMessenger.of(
      messengerContext,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  CheckoutDeliverySelection _resolvedSelection(CartSellerGroup group) {
    final deliverySelection =
        ref.read(checkoutDeliveryProvider)[widget.sellerId] ??
        const CheckoutDeliverySelection();
    final deliveryConfig = checkoutDeliveryConfigFor(
      group,
      vendorFulfillment: ref
          .read(checkoutVendorFulfillmentProvider(widget.sellerId))
          .maybeWhen(data: (value) => value, orElse: () => null),
    );
    return resolveCheckoutDeliverySelection(
      selection: deliverySelection,
      config: deliveryConfig,
    );
  }

  Future<void> proceedToConfirmation() async {
    if (_isProceeding) return;

    final group = _sellerGroup(ref.read(cartProvider));
    if (group == null) {
      _showMessage('No items found for this seller');
      return;
    }

    var resolvedSelection = _resolvedSelection(group);
    if (resolvedSelection.isDelivery) {
      final addressId = _selectedAddress()?.id;
      if (addressId == null || addressId.isEmpty) {
        if (!mounted) return;
        await _openSavedAddresses();
        return;
      }
    }

    if (!AppConfig.useApi) {
      HapticFeedback.mediumImpact();
      setState(() => _isProceeding = true);
      try {
        await openCheckoutConfirmation(context, widget.sellerId);
      } finally {
        if (mounted) {
          setState(() => _isProceeding = false);
        }
      }
      return;
    }

    if (!ref.read(onboardingProvider).isAuthenticated) {
      if (!mounted) return;
      await handleSessionExpired(ref, context);
      return;
    }

    final vendorFulfillment = ref
        .read(checkoutVendorFulfillmentProvider(widget.sellerId))
        .maybeWhen(data: (value) => value, orElse: () => null);
    final deliveryFee = checkoutDeliveryFee(
      group: group,
      selection: resolvedSelection,
      vendorFulfillment: vendorFulfillment,
    );
    final appliedCoupon = ref.read(cartProvider).appliedCoupon;
    final couponForSeller = appliedCoupon?.vendorId == widget.sellerId
        ? appliedCoupon
        : null;
    final couponDiscount = couponForSeller?.discountRupees ?? 0;
    final totalPayable = checkoutTotalPayable(
      group: group,
      selection: resolvedSelection,
      vendorFulfillment: vendorFulfillment,
      couponDiscountRupees: couponDiscount,
    );

    String? addressId;
    if (resolvedSelection.isDelivery) {
      addressId = _selectedAddress()?.id;
    }

    final fulfillmentType = _fulfillmentType(resolvedSelection);
    final paymentMode = _paymentMode();
    final couponCode = couponForSeller?.code;
    final cartLines = List<CartLineItem>.from(group.items);
    final pendingOrderId = newPendingPlaceOrderId();
    final deliveryAddress = resolvedSelection.isDelivery
        ? _formatAddress()
        : null;

    final optimisticDetail = buildOptimisticOrderDetail(
      pendingOrderId: pendingOrderId,
      group: group,
      paymentMethod: _paymentMethod,
      fulfillmentTypeApi: fulfillmentType,
      totalPayable: totalPayable,
      deliveryFee: deliveryFee,
      couponDiscountRupees: couponDiscount,
      deliveryAddress: deliveryAddress,
      couponLabel: couponForSeller?.label,
    );
    final optimisticActive = buildOptimisticActiveOrder(
      pendingOrderId: pendingOrderId,
      group: group,
      fulfillmentTypeApi: fulfillmentType,
      totalPayable: totalPayable,
    );

    HapticFeedback.mediumImpact();
    ref.read(pendingPlaceOrderProvider.notifier).stage(pendingOrderId, optimisticDetail);
    ref.read(ordersProvider.notifier).stageActiveOrder(optimisticActive);
    ref.read(cartProvider.notifier).removeSellerItems(widget.sellerId);
    ref.read(profileProvider.notifier).recordPlacedOrder();
    openPlacedOrder(pendingOrderId);
    HapticFeedback.lightImpact();

    unawaited(
      completeCheckoutPlaceOrder(
        ref,
        pendingOrderId: pendingOrderId,
        payload: CheckoutPlacePayload(
          sellerId: widget.sellerId,
          cartLines: cartLines,
          fulfillmentType: fulfillmentType,
          paymentMode: paymentMode,
          customerAddressId: addressId,
          fastDelivery: resolvedSelection.fastDeliveryEnabled,
          couponCode: couponCode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    ref.watch(profileAddressesProvider);
    ref.watch(onboardingProvider.select((state) => state.isAuthenticated));
    final group = _sellerGroup(cart);
    final fulfillmentAsync = ref.watch(
      checkoutVendorFulfillmentProvider(widget.sellerId),
    );

    if (group == null) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              CheckoutHeader(onBack: () => popOrGoHome(context)),
              Expanded(
                child: Center(
                  child: _isProceeding
                      ? const CircularProgressIndicator()
                      : const Text('No items found for this seller.'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return fulfillmentAsync.when(
      skipLoadingOnReload: true,
      loading: () => Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              CheckoutHeader(onBack: () => popOrGoHome(context)),
              VGapPx(12),
              CheckoutOrderSummaryCard(group: group),
              const Expanded(child: SkeletonListBody(showAvatar: false)),
              CheckoutBottomBar(
                totalPayable: group.itemTotal,
                selectedMethod: _paymentMethod,
                isLoading: true,
                loadingLabel: 'Loading…',
                onProceed: () {},
              ),
            ],
          ),
        ),
      ),
      error: (error, _) => Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              CheckoutHeader(onBack: () => popOrGoHome(context)),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(error.toString(), textAlign: TextAlign.center),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      data: (vendorFulfillment) => _buildCheckoutBody(
        group: group,
        vendorFulfillment: vendorFulfillment,
      ),
    );
  }

  Widget _buildCheckoutBody({
    required CartSellerGroup group,
    required VendorCheckoutFulfillment vendorFulfillment,
  }) {
    final deliverySelection = watchCheckoutDeliverySelection(
      ref,
      widget.sellerId,
    );
    final deliveryNotifier = checkoutDeliveryNotifier(ref, widget.sellerId);

    final deliveryConfig = checkoutDeliveryConfigFor(
      group,
      vendorFulfillment: vendorFulfillment,
    );
    _syncDeliverySelectionIfNeeded(deliveryConfig, deliverySelection);
    final resolvedSelection = resolveCheckoutDeliverySelection(
      selection: deliverySelection,
      config: deliveryConfig,
    );

    final isDelivery = resolvedSelection.isDelivery;
    final deliveryFee = checkoutDeliveryFee(
      group: group,
      selection: resolvedSelection,
      vendorFulfillment: vendorFulfillment,
    );
    final appliedCoupon = ref.watch(cartProvider).appliedCoupon;
    final couponForSeller = appliedCoupon?.vendorId == widget.sellerId
        ? appliedCoupon
        : null;
    final couponDiscount = couponForSeller?.discountRupees ?? 0;
    final totalPayable = checkoutTotalPayable(
      group: group,
      selection: resolvedSelection,
      vendorFulfillment: vendorFulfillment,
      couponDiscountRupees: couponDiscount,
    );

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            CheckoutHeader(onBack: () => popOrGoHome(context)),
            VGapPx(12),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  CheckoutOrderSummaryCard(group: group),
                  if (vendorFulfillment.isBusy) ...[
                    VGapPx(12),
                    const ShopHighDemandNotice(),
                  ],
                  if (group.totalSavings > 0) ...[
                    VGapPx(12),
                    CheckoutSavingsBanner(savings: group.totalSavings),
                  ],
                  VGapPx(12),
                  CheckoutDeliveryOptionCard(
                    config: deliveryConfig,
                    selection: resolvedSelection,
                    onModeSelected: deliveryNotifier.setMode,
                  ),
                  if (isDelivery) ...[
                    VGapPx(12),
                    CheckoutAddressCard(
                      addressLine: _formatAddress(),
                      hasAddress: _selectedAddress() != null,
                      onChange: _openSavedAddresses,
                    ),
                    if (deliveryConfig.supportsFastDelivery) ...[
                      VGapPx(12),
                      CheckoutFastDeliveryCard(
                        enabled: resolvedSelection.fastDeliveryEnabled,
                        surcharge: deliveryConfig.fastDeliverySurcharge,
                        onChanged: deliveryNotifier.setFastDelivery,
                      ),
                    ],
                    if (deliveryFee > 0 || deliveryConfig.deliveryFee > 0) ...[
                      VGapPx(12),
                      CheckoutDeliveryFeeCard(
                        deliveryFee: deliveryFee,
                        fastDeliveryEnabled:
                            resolvedSelection.fastDeliveryEnabled,
                        fastDeliverySurcharge:
                            deliveryConfig.fastDeliverySurcharge,
                      ),
                    ],
                  ],
                  VGapPx(12),
                  CartCouponCard(
                    applied: couponForSeller != null,
                    couponLabel: couponForSeller?.label,
                    onApply: () => _handleCouponTap(
                      couponForSeller != null,
                      deliveryFee,
                    ),
                  ),
                  VGapPx(14),
                  CartBillDetails(
                    totalMrp: group.totalMrp,
                    subtotal: group.itemTotal,
                    totalSavings: group.totalSavings,
                    deliveryFees: deliveryFee,
                    grandTotal: totalPayable,
                    itemCount: group.itemCount,
                  ),
                  VGapPx(12),
                  CheckoutPaymentCard(
                    selectedMethod: _paymentMethod,
                    onMethodSelected: (method) {
                      setState(() => _paymentMethod = method);
                    },
                  ),
                  VGapPx(24),
                ],
              ),
            ),
            CheckoutBottomBar(
              totalPayable: totalPayable,
              selectedMethod: _paymentMethod,
              isLoading: _isProceeding,
              loadingLabel: _placeOrderStatus,
              onProceed: proceedToConfirmation,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleCouponTap(bool couponApplied, int deliveryFee) async {
    final notifier = ref.read(cartProvider.notifier);
    if (couponApplied) {
      notifier.clearCoupon();
      return;
    }

    if (!AppConfig.useApi) {
      _showMessage('Coupons require API mode');
      return;
    }

    final code = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Apply coupon'),
          content: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'Enter coupon code'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );

    if (code == null || code.isEmpty) return;

    try {
      await notifier.applyCoupon(
        code: code,
        vendorId: widget.sellerId,
        paymentMode: _paymentMethod.apiValue,
        deliveryFeeMinor: deliveryFee * 100,
      );
      _showMessage('Coupon applied');
    } on ApiException catch (error) {
      _showMessage(error.message);
    } on Object catch (error) {
      _showMessage(error.toString());
    }
  }
}
