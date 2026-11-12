import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_app/features/home/application/home_active_order_peek.dart';
import 'package:customer_app/features/home/application/home_active_order_peek_dismiss_provider.dart';
import 'package:customer_app/features/orders/data/orders_models.dart';

ActiveOrder _order(OrderStage stage, {String? statusLabel}) {
  return ActiveOrder(
    id: 'o1',
    orderNumber: 'NW-1',
    productName: 'Tea',
    sellerName: 'Chai Corner',
    imageColor: Colors.orange,
    placeholderIcon: Icons.shopping_bag,
    currentStage: stage,
    activityType: OrderActivityType.delivery,
    locality: 'MG Road',
    totalAmount: 120,
    placedAt: DateTime(2026, 1, 1),
    statusLabel: statusLabel,
  );
}

void main() {
  test('primaryHomeActiveOrder prefers in-progress orders', () {
    final picked = primaryHomeActiveOrder([
      _order(OrderStage.delivered),
      _order(OrderStage.packing),
    ]);
    expect(picked?.currentStage, OrderStage.packing);
  });

  test('primaryHomeActiveOrder includes payment-pending delivered orders', () {
    final picked = primaryHomeActiveOrder([
      _order(OrderStage.delivered, statusLabel: 'Complete UPI payment'),
    ]);
    expect(picked, isNotNull);
  });

  test('active order peek hides when dismissed for that order id', () {
    final order = _order(OrderStage.packing);
    expect(isHomeActiveOrderPeekVisible(order, null), isTrue);
    expect(isHomeActiveOrderPeekVisible(order, order.id), isFalse);
    expect(isHomeActiveOrderPeekVisible(order, 'other'), isTrue);
  });
}
