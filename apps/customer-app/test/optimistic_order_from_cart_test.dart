import 'package:customer_app/features/cart/application/optimistic_order_from_cart.dart';
import 'package:customer_app/features/cart/data/cart_models.dart';
import 'package:customer_app/features/cart/data/checkout_constants.dart';
import 'package:customer_app/features/orders/data/orders_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  test('pending place order ids are recognizable', () {
    final id = newPendingPlaceOrderId();
    expect(isPendingPlaceOrderId(id), isTrue);
    expect(isPendingPlaceOrderId('order-real-uuid'), isFalse);
  });

  test('optimistic order detail shows placed stage immediately', () {
    const group = CartSellerGroup(
      sellerId: 'shop-1',
      sellerName: 'Test Shop',
      items: [
        CartLineItem(
          productId: 'p1',
          productName: 'Item',
          sellerId: 'shop-1',
          sellerName: 'Test Shop',
          unitPrice: 100,
          mrp: 120,
          quantity: 2,
          imageColor: Colors.blue,
          placeholderIcon: LucideIcons.package,
        ),
      ],
    );

    final detail = buildOptimisticOrderDetail(
      pendingOrderId: newPendingPlaceOrderId(),
      group: group,
      paymentMethod: CheckoutPaymentMethod.cod,
      fulfillmentTypeApi: 'VENDOR_DELIVERY',
      totalPayable: 149,
      deliveryFee: 49,
      couponDiscountRupees: 0,
    );

    expect(detail.currentStage, OrderStage.initiated);
    expect(detail.rawOrderStatus, 'PENDING_VENDOR_ACCEPTANCE');
    expect(detail.bill.totalAmount, 149);
  });
}
