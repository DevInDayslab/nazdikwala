import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/routing/routes.dart';

void openOrderDetail(String orderId) {
  final context = rootNavigatorKey.currentContext;
  if (context == null) {
    return;
  }
  context.push(AppRoutes.orderDetailPath(orderId));
}

/// Leaves checkout and shows the live order. Safe after Razorpay's native sheet.
void openPlacedOrder(String orderId) {
  final context = rootNavigatorKey.currentContext;
  if (context == null) {
    return;
  }
  GoRouter.of(context).go(AppRoutes.orderDetailPath(orderId));
}

void replacePlacedOrderRoute(String fromOrderId, String toOrderId) {
  if (fromOrderId == toOrderId) return;
  final context = rootNavigatorKey.currentContext;
  if (context == null) {
    return;
  }
  final router = GoRouter.of(context);
  if (router.state.uri.path == AppRoutes.orderDetailPath(fromOrderId)) {
    router.go(AppRoutes.orderDetailPath(toOrderId));
  }
}

bool shouldClearSellerCartAfterPlace({
  required bool isRazorpay,
  required bool razorpayCaptured,
}) {
  return !isRazorpay || razorpayCaptured;
}
