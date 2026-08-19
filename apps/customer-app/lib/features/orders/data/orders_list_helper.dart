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
    OrderStage.delivered => 'Delivered',
  };
}

String activeOrderStatusSubtitle(ActiveOrder order) {
  if (order.currentStage == OrderStage.outForDelivery &&
      order.etaMinutes != null) {
    return 'Arriving in ${order.etaMinutes} minutes';
  }

  if (order.currentStage == OrderStage.delivered) {
    return order.deliveredLabel ?? 'Delivered';
  }

  return 'Order #${order.orderNumber}';
}
