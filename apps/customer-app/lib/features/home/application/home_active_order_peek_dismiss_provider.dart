import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../orders/data/orders_models.dart';

final homeActiveOrderPeekDismissedProvider =
    NotifierProvider<HomeActiveOrderPeekDismissedNotifier, String?>(
      HomeActiveOrderPeekDismissedNotifier.new,
    );

/// Order id for which the home active-order peek was dismissed (per session).
class HomeActiveOrderPeekDismissedNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void dismiss(String orderId) => state = orderId;
}

bool isHomeActiveOrderPeekVisible(
  ActiveOrder? order,
  String? dismissedOrderId,
) {
  if (order == null) return false;
  return dismissedOrderId != order.id;
}
