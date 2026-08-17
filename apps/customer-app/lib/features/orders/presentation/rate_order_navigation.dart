import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/routing/routes.dart';

void openRateOrder(String orderId) {
  final context = rootNavigatorKey.currentContext;
  if (context == null) {
    return;
  }
  context.push(AppRoutes.rateOrderPath(orderId));
}
