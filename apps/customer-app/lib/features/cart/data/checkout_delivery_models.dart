import '../../../core/copy/shop_operational_copy.dart';
import '../../products/data/product_models.dart';
import '../../products/data/products_mock_data.dart';
import 'cart_formatters.dart';
import 'cart_models.dart';

/// Vendor-level delivery settings used at checkout.
class VendorCheckoutFulfillment {
  const VendorCheckoutFulfillment({
    required this.supportsDelivery,
    this.deliveryFeeMinor = 0,
    this.supportsFastDelivery = false,
    this.fastDeliverySurchargeMinor = 0,
    this.operationalStatus,
  });

  final bool supportsDelivery;
  final int deliveryFeeMinor;
  final bool supportsFastDelivery;
  final int fastDeliverySurchargeMinor;
  final String? operationalStatus;

  bool get isBusy => vendorOperationalStatusIsBusy(operationalStatus);

  int get deliveryFeeRupees => (deliveryFeeMinor / 100).round();

  int get fastDeliverySurchargeRupees =>
      (fastDeliverySurchargeMinor / 100).round();
}

enum CheckoutDeliveryMode {
  pickup,
  deliveryToAddress,
}

class CheckoutDeliveryConfig {
  const CheckoutDeliveryConfig({
    required this.supportsPickup,
    required this.supportsDelivery,
    required this.supportsFastDelivery,
    this.pickupOption,
    this.deliveryOption,
    required this.deliveryFee,
    required this.fastDeliverySurcharge,
  });

  final bool supportsPickup;
  final bool supportsDelivery;
  final bool supportsFastDelivery;
  final ProductFulfillmentOption? pickupOption;
  final ProductFulfillmentOption? deliveryOption;
  final int deliveryFee;
  final int fastDeliverySurcharge;

  String get pickupLabel => pickupOption?.title ?? 'Pickup by Self';

  String get pickupSubtitle =>
      pickupOption?.subtitle ?? 'No delivery charges';

  String get deliveryLabel =>
      deliveryOption?.title ?? 'Delivery to Address';

  String get deliverySubtitle =>
      deliveryOption?.subtitle ??
      (deliveryFee > 0
          ? 'Delivery charges will be applied according to the distance'
          : 'No delivery charges');

  int deliveryFeeFor({
    required CheckoutDeliveryMode mode,
    required bool fastDeliveryEnabled,
  }) {
    if (mode != CheckoutDeliveryMode.deliveryToAddress) {
      return 0;
    }
    var fee = deliveryFee;
    if (fastDeliveryEnabled && supportsFastDelivery) {
      fee += fastDeliverySurcharge;
    }
    return fee;
  }
}

class CheckoutDeliverySelection {
  const CheckoutDeliverySelection({
    this.mode = CheckoutDeliveryMode.pickup,
    this.fastDeliveryEnabled = false,
  });

  final CheckoutDeliveryMode mode;
  final bool fastDeliveryEnabled;

  bool get isDelivery => mode == CheckoutDeliveryMode.deliveryToAddress;

  CheckoutDeliverySelection copyWith({
    CheckoutDeliveryMode? mode,
    bool? fastDeliveryEnabled,
  }) {
    return CheckoutDeliverySelection(
      mode: mode ?? this.mode,
      fastDeliveryEnabled: fastDeliveryEnabled ?? this.fastDeliveryEnabled,
    );
  }
}

abstract final class CheckoutDeliveryResolver {
  static CheckoutDeliveryConfig resolve(
    CartSellerGroup group, {
    VendorCheckoutFulfillment? vendorFulfillment,
    required bool shopSupportsFastDelivery,
    int? shopFastDeliverySurcharge,
  }) {
    if (vendorFulfillment != null) {
      return _resolveFromVendor(vendorFulfillment);
    }

    ProductFulfillmentOption? pickupOption;
    ProductFulfillmentOption? deliveryOption;
    var supportsPickup = false;
    var supportsDelivery = true;
    var maxDeliveryFee = 0;

    for (final item in group.items) {
      final product = ProductsMockData.tryDetailFor(item.productId);
      if (product == null) {
        supportsDelivery = false;
        continue;
      }

      ProductFulfillmentOption? itemPickup;
      ProductFulfillmentOption? itemDelivery;

      for (final option in product.fulfillmentOptions) {
        if (option.type == ProductFulfillmentType.pickup) {
          itemPickup = option;
        } else if (option.type == ProductFulfillmentType.delivery) {
          itemDelivery = option;
        }
      }

      if (itemPickup != null) {
        supportsPickup = true;
        pickupOption ??= itemPickup;
      } else {
        supportsPickup = false;
      }

      if (itemDelivery == null) {
        supportsDelivery = false;
      } else {
        deliveryOption ??= itemDelivery;
        maxDeliveryFee = _max(
          maxDeliveryFee,
          _parseDeliveryFee(itemDelivery.subtitle),
        );
      }
    }

    final fastDeliverySurcharge = shopSupportsFastDelivery
        ? (shopFastDeliverySurcharge ?? 0)
        : 0;

    return CheckoutDeliveryConfig(
      supportsPickup: supportsPickup,
      supportsDelivery: supportsDelivery,
      supportsFastDelivery: shopSupportsFastDelivery && supportsDelivery,
      pickupOption: pickupOption,
      deliveryOption: deliveryOption,
      deliveryFee: maxDeliveryFee,
      fastDeliverySurcharge: fastDeliverySurcharge,
    );
  }

  static CheckoutDeliveryConfig _resolveFromVendor(
    VendorCheckoutFulfillment vendorFulfillment,
  ) {
    final deliveryFee = vendorFulfillment.deliveryFeeRupees;
    const pickupOption = ProductFulfillmentOption(
      type: ProductFulfillmentType.pickup,
      title: 'Pickup by Self',
      subtitle: 'No delivery charges',
    );
    final deliveryOption = vendorFulfillment.supportsDelivery
        ? ProductFulfillmentOption(
            type: ProductFulfillmentType.delivery,
            title: 'Delivery to Address',
            subtitle: deliveryFee > 0
                ? 'Delivery charges will be applied according to the distance'
                : 'No delivery charges',
          )
        : null;

    return CheckoutDeliveryConfig(
      supportsPickup: true,
      supportsDelivery: vendorFulfillment.supportsDelivery,
      supportsFastDelivery: vendorFulfillment.supportsFastDelivery &&
          vendorFulfillment.supportsDelivery,
      pickupOption: pickupOption,
      deliveryOption: deliveryOption,
      deliveryFee: deliveryFee,
      fastDeliverySurcharge: vendorFulfillment.fastDeliverySurchargeRupees,
    );
  }

  static int _parseDeliveryFee(String subtitle) {
    final normalized = subtitle.toLowerCase();
    if (normalized.contains('no delivery') ||
        normalized.contains('free delivery') ||
        normalized.contains('no charges')) {
      return 0;
    }

    final match = RegExp(r'₹\s*([\d,]+)').firstMatch(subtitle);
    if (match != null) {
      return CartFormatters.parseInr(match.group(1)!);
    }

    return CartFormatters.parseInr(subtitle);
  }

  static int _max(int a, int b) => a > b ? a : b;
}
