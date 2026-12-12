import 'orders_models.dart';

String activeOrderStatusLabel(ActiveOrder order) {
  if (order.statusLabel != null && order.statusLabel!.isNotEmpty) {
    return order.statusLabel!;
  }

  return switch (order.currentStage) {
    OrderStage.initiated => 'Order placed',
    OrderStage.confirmed => 'Confirmed',
    OrderStage.packing => 'Packing',
    OrderStage.outForDelivery => 'Out for delivery',
    OrderStage.delivered =>
      order.activityType == OrderActivityType.pickup
          ? 'Picked up'
          : 'Delivered',
  };
}

String activeOrderStatusSubtitle(ActiveOrder order) {
  if (order.currentStage == OrderStage.outForDelivery &&
      order.etaMinutes != null) {
    return 'Arriving in ${order.etaMinutes} minutes';
  }

  if (order.currentStage == OrderStage.delivered) {
    if (order.activityType == OrderActivityType.pickup) {
      return order.deliveredLabel ?? 'Picked up';
    }
    return order.deliveredLabel ?? 'Delivered';
  }

  return 'Order #${order.orderNumber}';
}
