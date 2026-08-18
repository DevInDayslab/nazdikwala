import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/cart_provider.dart';
import 'checkout_navigation.dart';
import 'widgets/cart_widgets.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: cart.isEmpty
            ? const CartEmptyState()
            : Column(
                children: [
                  CartHeader(itemCount: cart.totalItemCount),
                  VGapPx(16),
                  Expanded(
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      children: [
                        ...cart.sellerGroups.map((group) {
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: context.r.rh(12),
                            ),
                            child: CartSellerSection(
                              group: group,
                              onIncrement: notifier.incrementQuantity,
                              onDecrement: notifier.decrementQuantity,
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
                        CartOrderSummary(
                          subtotal: cart.subtotal,
                          totalSavings: cart.totalSavings,
                          grandTotal: cart.grandTotal,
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
