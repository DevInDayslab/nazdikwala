import '../../orders/data/orders_models.dart';

ActiveOrder? primaryHomeActiveOrder(List<ActiveOrder> orders) {
  for (final order in orders) {
    if (_needsHomeOrderPeek(order)) {
      return order;
    }
  }
  return null;
}

bool _needsHomeOrderPeek(ActiveOrder order) {
  if (order.currentStage != OrderStage.delivered) {
    return true;
  }
  final label = order.statusLabel?.toLowerCase() ?? '';
  return label.contains('payment') || label.contains('pay');
}
