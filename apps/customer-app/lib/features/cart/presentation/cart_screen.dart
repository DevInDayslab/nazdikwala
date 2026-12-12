import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/routing/app_back.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/cart_provider.dart';
import '../application/checkout_delivery_provider.dart';
import '../data/cart_models.dart';
import '../data/checkout_delivery_models.dart';
import 'checkout_navigation.dart';
import 'widgets/cart_widgets.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  CartCategoryFilter _filter = CartCategoryFilter.all;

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
    final deliverySessions = ref.watch(checkoutDeliveryProvider);
    final groups = _filteredGroups(cart.sellerGroups, deliverySessions);
    final r = context.r;

    // One shop: its checkout stays pinned under the thumb.
    final pinned = groups.length == 1 ? groups.single : null;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Dark status bar icons on these pale headers.
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.tile,
        bottomNavigationBar: pinned == null
            ? null
            : Container(
                color: AppColors.surface,
                padding: EdgeInsets.fromLTRB(
                  r.rw(16),
                  r.rh(10),
                  r.rw(16),
                  r.rh(10),
                ),
                child: SafeArea(
                  top: false,
                  child: CartCheckoutButton(
                    onTap: () => openCheckout(context, pinned.sellerId),
                    amount: pinned.itemTotal,
                  ),
                ),
              ),
        body: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  CartHeader(
                    itemCount: cart.totalItemCount,
                    onBack: () => popOrGoHome(context),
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
                      padding: EdgeInsets.only(
                        bottom: r.rh(28) + MediaQuery.paddingOf(context).bottom,
                      ),
                      children: [
                        VGapPx(8),
                        VGapPx(8),
                        ...groups.map((group) {
                          return Padding(
                            padding: EdgeInsets.only(bottom: r.rh(14)),
                            child: CartSellerSection(
                              group: group,
                              onIncrement: notifier.incrementQuantity,
                              onDecrement: notifier.decrementQuantity,
                              onRemove: notifier.removeItem,
                              onCheckout: pinned != null
                                  ? null
                                  : () => openCheckout(context, group.sellerId),
                            ),
                          );
                        }),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
