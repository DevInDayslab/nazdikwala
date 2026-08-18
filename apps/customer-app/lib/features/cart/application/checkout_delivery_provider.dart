import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shops/data/shops_mock_data.dart';
import '../data/cart_models.dart';
import '../data/checkout_delivery_models.dart';

final checkoutDeliveryProvider =
    NotifierProvider<CheckoutDeliverySessionsNotifier,
        Map<String, CheckoutDeliverySelection>>(
  CheckoutDeliverySessionsNotifier.new,
);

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

CheckoutDeliveryConfig checkoutDeliveryConfigFor(CartSellerGroup group) {
  final shop = ShopsMockData.shopById(group.sellerId);
  final offer = shop?.offer?.toLowerCase() ?? '';
  final shopFastDelivery = offer.contains('same day') ||
      offer.contains('fast delivery') ||
      offer.contains('express');

  final config = CheckoutDeliveryResolver.resolve(
    group,
    shopSupportsFastDelivery: false,
    shopFastDeliverySurcharge: _fastDeliverySurchargeFromOffer(offer),
  );

  if (!config.supportsDelivery) {
    return config;
  }

  return CheckoutDeliveryConfig(
    supportsPickup: config.supportsPickup,
    supportsDelivery: config.supportsDelivery,
    supportsFastDelivery: true,
    pickupOption: config.pickupOption,
    deliveryOption: config.deliveryOption,
    deliveryFee: config.deliveryFee,
    fastDeliverySurcharge: shopFastDelivery
        ? config.fastDeliverySurcharge
        : 0,
  );
}

int _fastDeliverySurchargeFromOffer(String offer) {
  final match = RegExp(r'₹\s*([\d,]+)').firstMatch(offer);
  if (match != null) {
    return int.parse(match.group(1)!.replaceAll(',', ''));
  }
  return 0;
}

int checkoutDeliveryFee({
  required CartSellerGroup group,
  required CheckoutDeliverySelection selection,
}) {
  final config = checkoutDeliveryConfigFor(group);
  return config.deliveryFeeFor(
    mode: selection.mode,
    fastDeliveryEnabled: selection.fastDeliveryEnabled,
  );
}

int checkoutTotalPayable({
  required CartSellerGroup group,
  required CheckoutDeliverySelection selection,
}) {
  return group.itemTotal + checkoutDeliveryFee(group: group, selection: selection);
}

CheckoutDeliverySelection resolveCheckoutDeliverySelection({
  required CheckoutDeliverySelection selection,
  required CheckoutDeliveryConfig config,
}) {
  if (!config.supportsDelivery && selection.isDelivery) {
    return const CheckoutDeliverySelection();
  }

  if (!config.supportsPickup && config.supportsDelivery) {
    return selection.copyWith(
      mode: CheckoutDeliveryMode.deliveryToAddress,
    );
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
  CheckoutDeliverySelection selection,
) {
  return resolveCheckoutDeliverySelection(
    selection: selection,
    config: checkoutDeliveryConfigFor(group),
  );
}

int cartTotalDeliveryFees(
  CartState cart,
  Map<String, CheckoutDeliverySelection> sessions,
) {
  return cart.sellerGroups.fold(0, (sum, group) {
    final selection = resolvedDeliverySelectionFor(
      group,
      sessions[group.sellerId] ?? const CheckoutDeliverySelection(),
    );
    return sum +
        checkoutDeliveryFee(group: group, selection: selection);
  });
}

int cartPayableGrandTotal(
  CartState cart,
  Map<String, CheckoutDeliverySelection> sessions,
) {
  return cart.sellerGroups.fold(0, (sum, group) {
    final selection = resolvedDeliverySelectionFor(
      group,
      sessions[group.sellerId] ?? const CheckoutDeliverySelection(),
    );
    return sum + checkoutTotalPayable(group: group, selection: selection);
  });
}
