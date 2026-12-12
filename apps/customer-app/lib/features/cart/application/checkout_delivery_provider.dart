import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../shops/data/shops_mock_data.dart';
import '../data/cart_models.dart';
import '../data/checkout_delivery_models.dart';

final checkoutDeliveryProvider =
    NotifierProvider<
      CheckoutDeliverySessionsNotifier,
      Map<String, CheckoutDeliverySelection>
    >(CheckoutDeliverySessionsNotifier.new);

final checkoutVendorFulfillmentProvider =
    FutureProvider.family<VendorCheckoutFulfillment, String>((
      ref,
      vendorId,
    ) async {
      if (!AppConfig.useApi) {
        final shop = ShopsMockData.shopById(vendorId);
        if (shop == null) {
          return const VendorCheckoutFulfillment(supportsDelivery: false);
        }
        return VendorCheckoutFulfillment(
          supportsDelivery: shop.supportsDelivery,
          deliveryFeeMinor: ShopsMockData.deliveryFeeMinorFor(vendorId),
        );
      }

      final vendor = await ref.watch(vendorDetailProvider(vendorId).future);
      return VendorCheckoutFulfillment(
        supportsDelivery: vendor.supportsDelivery,
        deliveryFeeMinor: vendor.deliveryFeeMinor,
        supportsFastDelivery: vendor.supportsFastDelivery,
        fastDeliverySurchargeMinor: vendor.fastDeliverySurchargeMinor,
        operationalStatus: vendor.operationalStatus,
      );
    });

class CheckoutDeliverySessionsNotifier
    extends Notifier<Map<String, CheckoutDeliverySelection>> {
  @override
  Map<String, CheckoutDeliverySelection> build() => {};

  CheckoutDeliverySelection selectionFor(String sellerId) {
    return state[sellerId] ?? const CheckoutDeliverySelection();
  }

  void setMode(String sellerId, CheckoutDeliveryMode mode) {
    final current = selectionFor(sellerId);
    state = {
      ...state,
      sellerId: current.copyWith(
        mode: mode,
        fastDeliveryEnabled: mode == CheckoutDeliveryMode.deliveryToAddress
            ? current.fastDeliveryEnabled
            : false,
      ),
    };
  }

  void setFastDelivery(String sellerId, bool enabled) {
    final current = selectionFor(sellerId);
    if (current.mode != CheckoutDeliveryMode.deliveryToAddress) {
      return;
    }
    state = {
      ...state,
      sellerId: current.copyWith(fastDeliveryEnabled: enabled),
    };
  }

  void reset(String sellerId) {
    final next = Map<String, CheckoutDeliverySelection>.from(state);
    next.remove(sellerId);
    state = next;
  }
}

CheckoutDeliverySelection watchCheckoutDeliverySelection(
  WidgetRef ref,
  String sellerId,
) {
  final sessions = ref.watch(checkoutDeliveryProvider);
  return sessions[sellerId] ?? const CheckoutDeliverySelection();
}

CheckoutDeliveryNotifier checkoutDeliveryNotifier(
  WidgetRef ref,
  String sellerId,
) {
  return CheckoutDeliveryNotifier(
    ref.read(checkoutDeliveryProvider.notifier),
    sellerId,
  );
}

class CheckoutDeliveryNotifier {
  CheckoutDeliveryNotifier(this._notifier, this._sellerId);

  final CheckoutDeliverySessionsNotifier _notifier;
  final String _sellerId;

  void setMode(CheckoutDeliveryMode mode) => _notifier.setMode(_sellerId, mode);

  void setFastDelivery(bool enabled) =>
      _notifier.setFastDelivery(_sellerId, enabled);
}

CheckoutDeliveryConfig checkoutDeliveryConfigFor(
  CartSellerGroup group, {
  VendorCheckoutFulfillment? vendorFulfillment,
}) {
  if (vendorFulfillment != null) {
    return CheckoutDeliveryResolver.resolve(
      group,
      vendorFulfillment: vendorFulfillment,
      shopSupportsFastDelivery: false,
    );
  }

  if (AppConfig.useApi) {
    return CheckoutDeliveryResolver.resolve(
      group,
      vendorFulfillment: const VendorCheckoutFulfillment(
        supportsDelivery: false,
      ),
      shopSupportsFastDelivery: false,
    );
  }

  final shop = ShopsMockData.shopById(group.sellerId);
  if (shop != null) {
    return CheckoutDeliveryResolver.resolve(
      group,
      vendorFulfillment: VendorCheckoutFulfillment(
        supportsDelivery: shop.supportsDelivery,
        deliveryFeeMinor: ShopsMockData.deliveryFeeMinorFor(group.sellerId),
      ),
      shopSupportsFastDelivery: false,
    );
  }

  return CheckoutDeliveryResolver.resolve(
    group,
    shopSupportsFastDelivery: false,
  );
}

int checkoutDeliveryFee({
  required CartSellerGroup group,
  required CheckoutDeliverySelection selection,
  VendorCheckoutFulfillment? vendorFulfillment,
}) {
  final config = checkoutDeliveryConfigFor(
    group,
    vendorFulfillment: vendorFulfillment,
  );
  return config.deliveryFeeFor(
    mode: selection.mode,
    fastDeliveryEnabled: selection.fastDeliveryEnabled,
  );
}

int checkoutTotalPayable({
  required CartSellerGroup group,
  required CheckoutDeliverySelection selection,
  VendorCheckoutFulfillment? vendorFulfillment,
  int couponDiscountRupees = 0,
}) {
  final raw =
      group.itemTotal +
      checkoutDeliveryFee(
        group: group,
        selection: selection,
        vendorFulfillment: vendorFulfillment,
      ) -
      couponDiscountRupees;
  return raw < 0 ? 0 : raw;
}

CheckoutDeliverySelection resolveCheckoutDeliverySelection({
  required CheckoutDeliverySelection selection,
  required CheckoutDeliveryConfig config,
}) {
  if (!config.supportsDelivery && selection.isDelivery) {
    return const CheckoutDeliverySelection();
  }

  if (!config.supportsPickup && config.supportsDelivery) {
    return selection.copyWith(mode: CheckoutDeliveryMode.deliveryToAddress);
  }

  if (!selection.isDelivery && selection.fastDeliveryEnabled) {
    return selection.copyWith(fastDeliveryEnabled: false);
  }

  return selection;
}

String checkoutDeliverySummaryLabel({
  required CheckoutDeliverySelection selection,
  required CheckoutDeliveryConfig config,
}) {
  if (selection.mode == CheckoutDeliveryMode.pickup) {
    return '${config.pickupLabel} — ${config.pickupSubtitle}';
  }

  final base = config.deliveryLabel;
  if (selection.fastDeliveryEnabled && config.supportsFastDelivery) {
    return '$base — Fast delivery';
  }
  return '$base — ${config.deliverySubtitle}';
}

CheckoutDeliverySelection resolvedDeliverySelectionFor(
  CartSellerGroup group,
  CheckoutDeliverySelection selection, {
  VendorCheckoutFulfillment? vendorFulfillment,
}) {
  return resolveCheckoutDeliverySelection(
    selection: selection,
    config: checkoutDeliveryConfigFor(
      group,
      vendorFulfillment: vendorFulfillment,
    ),
  );
}

int cartTotalDeliveryFees(
  CartState cart,
  Map<String, CheckoutDeliverySelection> sessions, {
  Map<String, VendorCheckoutFulfillment>? vendorFulfillmentBySeller,
}) {
  return cart.sellerGroups.fold(0, (sum, group) {
    final selection = resolvedDeliverySelectionFor(
      group,
      sessions[group.sellerId] ?? const CheckoutDeliverySelection(),
      vendorFulfillment: vendorFulfillmentBySeller?[group.sellerId],
    );
    return sum +
        checkoutDeliveryFee(
          group: group,
          selection: selection,
          vendorFulfillment: vendorFulfillmentBySeller?[group.sellerId],
        );
  });
}

int cartPayableGrandTotal(
  CartState cart,
  Map<String, CheckoutDeliverySelection> sessions, {
  Map<String, VendorCheckoutFulfillment>? vendorFulfillmentBySeller,
}) {
  final total =
      cart.sellerGroups.fold(0, (sum, group) {
        final selection = resolvedDeliverySelectionFor(
          group,
          sessions[group.sellerId] ?? const CheckoutDeliverySelection(),
          vendorFulfillment: vendorFulfillmentBySeller?[group.sellerId],
        );
        return sum +
            checkoutTotalPayable(
              group: group,
              selection: selection,
              vendorFulfillment: vendorFulfillmentBySeller?[group.sellerId],
            );
      }) -
      ((cart.appliedCoupon?.discountMinor ?? 0) / 100).round();
  return total < 0 ? 0 : total;
}
