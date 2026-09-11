import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../auth/application/session_guard.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../orders/presentation/order_detail_navigation.dart';
import '../../profile/application/profile_provider.dart';
import '../application/cart_provider.dart';
import '../application/checkout_delivery_provider.dart';
import '../application/checkout_order_repository_provider.dart';
import '../data/cart_models.dart';
import '../data/checkout_address_format.dart';
import '../data/checkout_constants.dart';
import '../data/checkout_delivery_models.dart';
import '../data/checkout_razorpay_payment.dart';
import 'checkout_navigation.dart';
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

  Future<void> proceedToConfirmation() async {
    if (_isProceeding) return;
    setState(() => _isProceeding = true);
    try {
      if (!AppConfig.useApi) {
        await openCheckoutConfirmation(context, widget.sellerId);
        return;
      }

      final onboarding = ref.read(onboardingProvider);
      if (!onboarding.isAuthenticated) {
        throw const SessionExpiredException();
      }
      await ensureApiSession(ref);

      final cartNotifier = ref.read(cartProvider.notifier);
      await cartNotifier.syncSellerCart(widget.sellerId);

      final deliverySelection =
          ref.read(checkoutDeliveryProvider)[widget.sellerId] ??
          const CheckoutDeliverySelection();
      final group = _sellerGroup(ref.read(cartProvider));
      if (group == null) {
        throw Exception('No items found for this seller');
      }
      final deliveryConfig = checkoutDeliveryConfigFor(
        group,
        vendorFulfillment: ref
            .read(checkoutVendorFulfillmentProvider(widget.sellerId))
            .maybeWhen(data: (value) => value, orElse: () => null),
      );
      final resolvedSelection = resolveCheckoutDeliverySelection(
        selection: deliverySelection,
        config: deliveryConfig,
      );

      String? addressId;
      if (resolvedSelection.isDelivery) {
        final addresses = ref.read(profileProvider).addresses;
        final defaultAddress = addresses
            .where((a) => a.isDefault)
            .followedBy(addresses)
            .firstOrNull;
        addressId = defaultAddress?.id;
        if (addressId == null || addressId.isEmpty) {
          throw Exception('Add a delivery address before placing this order');
        }
      }

      final cart = ref.read(cartProvider);
      final couponCode = cart.appliedCoupon?.code;

      final order = await ref
          .read(checkoutOrderRepositoryProvider)
          .createOrder(
            vendorId: widget.sellerId,
            cartItems: group.items,
            fulfillmentType: _fulfillmentType(resolvedSelection),
            paymentMode: _paymentMode(),
            customerAddressId: addressId,
            fastDelivery: resolvedSelection.fastDeliveryEnabled,
            couponCode: couponCode,
          );

      var razorpayCaptured = !order.isRazorpay;
      String? paymentMessage;
      if (order.isRazorpay) {
        try {
          final profile = ref.read(profileProvider);
          await collectRazorpayForOrder(
            repository: ref.read(checkoutOrderRepositoryProvider),
            orderId: order.id,
            contact: profile.phone.isNotEmpty
                ? profile.phone
                : onboarding.phoneNumber,
            email: profile.email,
            customerName: profile.name.isNotEmpty
                ? profile.name
                : onboarding.fullName,
          );
          razorpayCaptured = true;
        } on StateError catch (error) {
          paymentMessage = error.message;
        } on ApiException catch (error) {
          paymentMessage = error.message;
        }
      }

      if (shouldClearSellerCartAfterPlace(
        isRazorpay: order.isRazorpay,
        razorpayCaptured: razorpayCaptured,
      )) {
        cartNotifier.removeSellerItems(widget.sellerId);
      }

      openPlacedOrder(order.id);
      if (paymentMessage != null) {
        _showMessage(paymentMessage);
      }
    } on SessionExpiredException catch (_) {
      if (!mounted) return;
      await handleSessionExpired(ref, context);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.isUnauthorized) {
        await handleSessionExpired(ref, context);
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } on Object catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _isProceeding = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    ref.watch(profileProvider);
    ref.watch(onboardingProvider);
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
      loading: () => Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              CheckoutHeader(onBack: () => popOrGoHome(context)),
              const Expanded(child: Center(child: CircularProgressIndicator())),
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
    final couponDiscount =
        ((ref.watch(cartProvider).appliedCoupon?.discountMinor ?? 0) / 100)
            .round();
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
                      onChange: () => context.push(AppRoutes.profileAddresses),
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
                  CheckoutTotalCard(
                    itemTotal: group.itemTotal,
                    deliveryFee: deliveryFee,
                    totalPayable: totalPayable,
                    savings: group.totalSavings,
                    couponDiscount: couponDiscount,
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
              onProceed: proceedToConfirmation,
            ),
          ],
        ),
      ),
    );
  }
}
