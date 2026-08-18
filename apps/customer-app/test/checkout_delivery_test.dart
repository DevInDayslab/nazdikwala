import 'package:flutter_test/flutter_test.dart';

import 'package:customer_app/features/cart/data/cart_models.dart';
import 'package:customer_app/features/cart/data/checkout_delivery_models.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  group('CheckoutDeliveryResolver', () {
    const group = CartSellerGroup(
      sellerId: 'shiv-electronics',
      sellerName: 'Shiv Electronics',
      items: [
        CartLineItem(
          productId: 'iphone-15',
          productName: 'iPhone 15 128GB',
          sellerId: 'shiv-electronics',
          sellerName: 'Shiv Electronics',
          unitPrice: 69999,
          mrp: 79900,
          quantity: 1,
          imageColor: Color(0xFF334155),
          placeholderIcon: LucideIcons.smartphone,
        ),
      ],
    );

    test('pickup mode applies zero delivery fee', () {
      final config = CheckoutDeliveryResolver.resolve(
        group,
        shopSupportsFastDelivery: false,
      );
      const selection = CheckoutDeliverySelection();

      expect(config.supportsPickup, isTrue);
      expect(config.supportsDelivery, isTrue);
      expect(config.deliveryFee, 99);
      expect(
        config.deliveryFeeFor(
          mode: CheckoutDeliveryMode.pickup,
          fastDeliveryEnabled: false,
        ),
        0,
      );
      expect(
        config.deliveryFeeFor(
          mode: selection.mode,
          fastDeliveryEnabled: selection.fastDeliveryEnabled,
        ),
        0,
      );
    });

    test('delivery mode applies parsed product delivery fee', () {
      final config = CheckoutDeliveryResolver.resolve(
        group,
        shopSupportsFastDelivery: false,
      );
      const selection = CheckoutDeliverySelection(
        mode: CheckoutDeliveryMode.deliveryToAddress,
      );

      expect(
        config.deliveryFeeFor(
          mode: selection.mode,
          fastDeliveryEnabled: selection.fastDeliveryEnabled,
        ),
        99,
      );
    });

    test('switching back to pickup removes delivery fee', () {
      final config = CheckoutDeliveryResolver.resolve(
        group,
        shopSupportsFastDelivery: false,
      );

      var selection = const CheckoutDeliverySelection(
        mode: CheckoutDeliveryMode.deliveryToAddress,
      );
      expect(
        config.deliveryFeeFor(
          mode: selection.mode,
          fastDeliveryEnabled: selection.fastDeliveryEnabled,
        ),
        99,
      );

      selection = const CheckoutDeliverySelection();
      expect(
        config.deliveryFeeFor(
          mode: selection.mode,
          fastDeliveryEnabled: selection.fastDeliveryEnabled,
        ),
        0,
      );
    });
  });
}
