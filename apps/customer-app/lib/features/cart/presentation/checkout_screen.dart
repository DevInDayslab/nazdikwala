import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/cart_provider.dart';
import '../application/checkout_delivery_provider.dart';
import '../data/cart_models.dart';
import '../data/checkout_constants.dart';
import '../data/checkout_delivery_models.dart';
import 'checkout_navigation.dart';
import 'widgets/checkout_payment_widgets.dart';
import 'widgets/checkout_widgets.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({
    super.key,
    required this.sellerId,
  });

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
        final notifier =
            checkoutDeliveryNotifier(ref, widget.sellerId);
        notifier.setMode(resolved.mode);
        notifier.setFastDelivery(resolved.fastDeliveryEnabled);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final profile = ref.watch(onboardingProvider);
    final group = _sellerGroup(cart);
    final deliverySelection =
        watchCheckoutDeliverySelection(ref, widget.sellerId);
    final deliveryNotifier =
        checkoutDeliveryNotifier(ref, widget.sellerId);

    if (group == null) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              CheckoutHeader(onBack: () => context.pop()),
              const Expanded(
                child: Center(
                  child: Text('No items found for this seller.'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final deliveryConfig = checkoutDeliveryConfigFor(group);
    _syncDeliverySelectionIfNeeded(deliveryConfig, deliverySelection);
    final resolvedSelection = resolveCheckoutDeliverySelection(
      selection: deliverySelection,
      config: deliveryConfig,
    );

    final isDelivery = resolvedSelection.isDelivery;
    final deliveryFee = checkoutDeliveryFee(
      group: group,
      selection: resolvedSelection,
    );
    final totalPayable = checkoutTotalPayable(
      group: group,
      selection: resolvedSelection,
    );

    Future<void> proceedToConfirmation() async {
      if (_isProceeding) return;
      setState(() => _isProceeding = true);
      try {
        await openCheckoutConfirmation(context, widget.sellerId);
      } finally {
        if (mounted) {
          setState(() => _isProceeding = false);
        }
      }
    }

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            CheckoutHeader(onBack: () => context.pop()),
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
                      addressLine: _formatAddress(profile),
                      onChange: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Address change coming soon'),
                          ),
                        );
                      },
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
