import 'orders_models.dart';

abstract final class OrdersFilters {
  static bool matches({
    required OrderCategoryFilter filter,
    required OrderActivityType activityType,
    required bool isFood,
  }) {
    return switch (filter) {
      OrderCategoryFilter.all => true,
      OrderCategoryFilter.delivery =>
        activityType == OrderActivityType.delivery,
      OrderCategoryFilter.pickup => activityType == OrderActivityType.pickup,
      OrderCategoryFilter.bookings => activityType == OrderActivityType.booking,
      OrderCategoryFilter.food => isFood,
    };
  }

  static List<ActiveOrder> active(
    List<ActiveOrder> orders,
    OrderCategoryFilter filter,
  ) {
    return orders
        .where(
          (order) => matches(
            filter: filter,
            activityType: order.activityType,
            isFood: order.isFood,
          ),
        )
        .toList();
  }

  static List<PastOrder> past(
    List<PastOrder> orders,
    OrderCategoryFilter filter,
  ) {
    return orders
        .where(
          (order) => matches(
            filter: filter,
            activityType: order.activityType,
            isFood: order.isFood,
          ),
        )
        .toList();
  }
}
