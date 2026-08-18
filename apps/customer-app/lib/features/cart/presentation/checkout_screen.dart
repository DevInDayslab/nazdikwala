import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/cart_provider.dart';
import '../data/cart_models.dart';
import '../data/checkout_constants.dart';
import 'checkout_navigation.dart';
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

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final profile = ref.watch(onboardingProvider);
    final group = _sellerGroup(cart);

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

    final deliveryFee = CheckoutConstants.standardDeliveryFee;
    final totalPayable = group.itemTotal + deliveryFee;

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
                  CheckoutOrderSummaryCard(
                    itemCount: group.itemCount,
                    sellerName: group.sellerName,
                    itemTotal: group.itemTotal,
                  ),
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
                  VGapPx(12),
                  CheckoutDeliveryFeeCard(deliveryFee: deliveryFee),
                  VGapPx(12),
                  CheckoutPaymentCard(
                    selectedMethod: _paymentMethod,
                    onMethodSelected: (method) {
                      setState(() => _paymentMethod = method);
                    },
                  ),
                  VGapPx(12),
                  CheckoutTotalCard(totalPayable: totalPayable),
                  VGapPx(24),
                ],
              ),
            ),
            CheckoutBottomBar(
              totalPayable: totalPayable,
              onProceed: () {
                openCheckoutConfirmation(context, widget.sellerId);
              },
            ),
          ],
        ),
      ),
    );
  }
}
