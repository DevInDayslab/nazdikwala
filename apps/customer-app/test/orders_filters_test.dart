import 'package:customer_app/features/orders/data/orders_filters.dart';
import 'package:customer_app/features/orders/data/orders_mock_data.dart';
import 'package:customer_app/features/orders/data/orders_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrdersFilters', () {
    test('all keeps every past order', () {
      final filtered = OrdersFilters.past(
        OrdersMockData.pastOrders,
        OrderCategoryFilter.all,
      );

      expect(filtered, hasLength(OrdersMockData.pastOrders.length));
    });

    test('pickup keeps only self-pickup orders', () {
      final filtered = OrdersFilters.past(
        OrdersMockData.pastOrders,
        OrderCategoryFilter.pickup,
      );

      expect(filtered, isNotEmpty);
      expect(
        filtered.every(
          (order) => order.activityType == OrderActivityType.pickup,
        ),
        isTrue,
      );
      expect(
        filtered.map((order) => order.storeName),
        contains('City Pharmacy'),
      );
    });

    test('bookings keeps service appointments', () {
      final filtered = OrdersFilters.past(
        OrdersMockData.pastOrders,
        OrderCategoryFilter.bookings,
      );

      expect(
        filtered.every(
          (order) => order.activityType == OrderActivityType.booking,
        ),
        isTrue,
      );
      expect(
        filtered.map((order) => order.storeName),
        containsAll(['Maa Tailors', 'Style Studio']),
      );
    });

    test('food keeps restaurant orders including cancelled ones', () {
      final filtered = OrdersFilters.past(
        OrdersMockData.pastOrders,
        OrderCategoryFilter.food,
      );

      expect(filtered.every((order) => order.isFood), isTrue);
      expect(
        filtered.map((order) => order.storeName),
        contains('Punjabi Dhaba'),
      );
    });

    test('delivery keeps home delivery orders from the active list', () {
      final filtered = OrdersFilters.active(
        OrdersMockData.activeOrders,
        OrderCategoryFilter.delivery,
      );

      expect(filtered, hasLength(2));
      expect(
        filtered.every(
          (order) => order.activityType == OrderActivityType.delivery,
        ),
        isTrue,
      );
    });

    test('food filter hides active electronics delivery', () {
      final filtered = OrdersFilters.active(
        OrdersMockData.activeOrders,
        OrderCategoryFilter.food,
      );

      expect(filtered, isEmpty);
    });
  });
}
