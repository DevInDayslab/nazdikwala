import 'package:customer_app/features/orders/application/orders_provider.dart';
import 'package:customer_app/features/orders/data/orders_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  ActiveOrder order(String id, OrderStage stage) {
    return ActiveOrder(
      id: id,
      orderNumber: 'NZ-$id',
      productName: 'Order',
      sellerName: 'Shop',
      imageColor: const Color(0xFF334155),
      placeholderIcon: LucideIcons.package,
      currentStage: stage,
      activityType: OrderActivityType.delivery,
      locality: 'Near you',
      totalAmount: 100,
      placedAt: DateTime(2026, 11, 12),
    );
  }

  test('sets pending review when status transitions to delivered', () {
    final previous = [order('o1', OrderStage.outForDelivery)];
    final next = [order('o1', OrderStage.delivered)];

    expect(
      newlyDeliveredOrderId(
        previous: previous,
        next: next,
        reviewedOrderIds: const {},
      ),
      'o1',
    );
  });

  test('does not prompt on first load of already-delivered orders', () {
    final next = [order('o1', OrderStage.delivered)];

    expect(
      newlyDeliveredOrderId(
        previous: const [],
        next: next,
        reviewedOrderIds: const {},
      ),
      isNull,
    );
  });

  test('does not re-prompt an already delivered order on later polls', () {
    final previous = [order('o1', OrderStage.delivered)];
    final next = [order('o1', OrderStage.delivered)];

    expect(
      newlyDeliveredOrderId(
        previous: previous,
        next: next,
        reviewedOrderIds: const {},
      ),
      isNull,
    );
  });
}
