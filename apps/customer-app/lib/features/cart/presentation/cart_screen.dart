import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/cart_provider.dart';
import '../application/checkout_delivery_provider.dart';
import 'checkout_navigation.dart';
import 'widgets/cart_widgets.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  String _deliveryAddressLine(OnboardingState profile) {
    final street = profile.street.isNotEmpty
        ? profile.street.replaceAll(' Zone 2', '')
        : 'MP Nagar';
    final city = profile.city.isNotEmpty ? profile.city : 'Bhopal';
    final pincode = profile.pincode.isNotEmpty ? profile.pincode : '462011';

    return '$street, $city $pincode';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);
    final profile = ref.watch(onboardingProvider);
    final deliverySessions = ref.watch(checkoutDeliveryProvider);
    final addressLabel =
        profile.addressLabel.isNotEmpty ? profile.addressLabel : 'Home';
    final addressLine = _deliveryAddressLine(profile);
    final deliveryFees = cartTotalDeliveryFees(cart, deliverySessions);
    final payableTotal = cartPayableGrandTotal(cart, deliverySessions);

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: cart.isEmpty
            ? const CartEmptyState()
            : Column(
                children: [
                  CartHeader(itemCount: cart.totalItemCount),
                  Expanded(
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.only(bottom: context.r.rh(8)),
                      children: [
                        CartSavingsBanner(totalSavings: cart.totalSavings),
                        VGapPx(12),
                        ...cart.sellerGroups.map((group) {
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: context.r.rh(12),
                            ),
                            child: CartSellerSection(
                              group: group,
                              addressLabel: addressLabel,
                              addressLine: addressLine,
                              onIncrement: notifier.incrementQuantity,
                              onDecrement: notifier.decrementQuantity,
                              onRemove: notifier.removeItem,
                              onCheckout: () {
                                openCheckout(context, group.sellerId);
                              },
                            ),
                          );
                        }),
                        CartCouponCard(
                          applied: cart.couponApplied,
                          onApply: notifier.toggleCoupon,
                        ),
                        VGapPx(12),
                        CartBillDetails(
                          totalMrp: cart.totalMrp,
                          subtotal: cart.subtotal,
                          totalSavings: cart.totalSavings,
                          deliveryFees: deliveryFees,
                          grandTotal: payableTotal,
                          itemCount: cart.totalItemCount,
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
