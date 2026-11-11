import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../data/checkout_constants.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/cart_provider.dart';
import '../application/checkout_delivery_provider.dart';
import '../data/cart_models.dart';
import '../data/checkout_delivery_models.dart';
import 'checkout_navigation.dart';
import 'widgets/cart_widgets.dart';
import '../../home/presentation/widgets/home_bottom_nav.dart';
import '../../shell/presentation/main_tab_scope.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  CartCategoryFilter _filter = CartCategoryFilter.all;

  String _deliveryAddressLine({
    required String streetRaw,
    required String cityRaw,
    required String pincodeRaw,
  }) {
    final street = streetRaw.isNotEmpty
        ? streetRaw.replaceAll(' Zone 2', '')
        : 'MP Nagar';
    final city = cityRaw.isNotEmpty ? cityRaw : 'Bhopal';
    final pincode = pincodeRaw.isNotEmpty ? pincodeRaw : '462011';

    return '$street, $city $pincode';
  }

  List<CartSellerGroup> _filteredGroups(
    List<CartSellerGroup> groups,
    Map<String, CheckoutDeliverySelection> sessions,
  ) {
    if (_filter == CartCategoryFilter.all) {
      return groups;
    }

    return groups.where((group) {
      final selection = resolvedDeliverySelectionFor(
        group,
        sessions[group.sellerId] ?? const CheckoutDeliverySelection(),
      );
      return _filter == CartCategoryFilter.delivery
          ? selection.isDelivery
          : !selection.isDelivery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);
    final profile = ref.watch(
      onboardingProvider.select(
        (state) => (
          isAuthenticated: state.isAuthenticated,
          addressLabel: state.addressLabel,
          street: state.street,
          city: state.city,
          pincode: state.pincode,
        ),
      ),
    );
    final deliverySessions = ref.watch(checkoutDeliveryProvider);
    final addressLabel = profile.addressLabel.isNotEmpty
        ? profile.addressLabel
        : 'Home';
    final addressLine = _deliveryAddressLine(
      streetRaw: profile.street,
      cityRaw: profile.city,
      pincodeRaw: profile.pincode,
    );
    final deliveryFees = cartTotalDeliveryFees(cart, deliverySessions);
    final payableTotal = cartPayableGrandTotal(cart, deliverySessions);
    final groups = _filteredGroups(cart.sellerGroups, deliverySessions);
    final syncError = cart.syncError;
    final needsLogin =
        notifier.isApiEnabled && !profile.isAuthenticated;
    final r = context.r;

    return MainTabScope(
      tab: HomeNavItem.cart,
      keepChildWhenInactive: true,
      child: Scaffold(
      backgroundColor: AppColors.homeBg,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                CartHeader(itemCount: cart.totalItemCount),
                if (needsLogin)
                  Padding(
                    padding: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), r.rh(8)),
                    child: Text(
                      'Sign in to sync your cart with the server.',
                      style: TextStyle(
                        fontSize: r.sp(12),
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                if (syncError != null && syncError.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), r.rh(8)),
                    child: Text(
                      syncError,
                      style: TextStyle(
                        fontSize: r.sp(12),
                        color: AppColors.error,
                      ),
                    ),
                  ),
                if (!cart.isEmpty)
                  CartCategoryTabs(
                    selected: _filter,
                    onSelected: (filter) {
                      setState(() => _filter = filter);
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: cart.isEmpty
                ? const CartEmptyState()
                : groups.isEmpty
                ? Center(
                    child: Text(
                      'No items found',
                      style: TextStyle(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(bottom: r.rh(28)),
                    children: [
                      VGapPx(8),
                      const CartSectionLabel(label: 'In your cart'),
                      ...groups.map((group) {
                        return Padding(
                          padding: EdgeInsets.only(bottom: r.rh(14)),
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
                        couponLabel: cart.appliedCoupon?.label,
                        onApply: () => _handleCouponTap(cart, groups),
                      ),
                      VGapPx(14),
                      CartBillDetails(
                        totalMrp: cart.totalMrp,
                        subtotal: cart.subtotal,
                        totalSavings: cart.totalSavings,
                        deliveryFees: deliveryFees,
                        grandTotal: payableTotal,
                        itemCount: cart.totalItemCount,
                      ),
                    ],
                  ),
          ),
        ],
      ),
      ),
    );
  }

  Future<void> _handleCouponTap(
    CartState cart,
    List<CartSellerGroup> groups,
  ) async {
    final notifier = ref.read(cartProvider.notifier);
    if (cart.couponApplied) {
      notifier.clearCoupon();
      return;
    }

    if (!AppConfig.useApi) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Coupons require API mode')),
      );
      return;
    }

    final vendorId = groups.isNotEmpty ? groups.first.sellerId : null;
    if (vendorId == null) {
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
      final deliverySessions = ref.read(checkoutDeliveryProvider);
      final deliveryFees = cartTotalDeliveryFees(cart, deliverySessions);
      await notifier.applyCoupon(
        code: code,
        vendorId: vendorId,
        paymentMode: CheckoutPaymentMethod.upi.apiValue,
        deliveryFeeMinor: deliveryFees * 100,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Coupon applied')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }
}
