import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../../core/routing/routes.dart';
import '../data/device_token_repository.dart';

void handleCustomerPushNavigation(
  GoRouter router,
  Map<String, String> payload,
) {
  final orderId = payload['orderId']?.trim();
  if (orderId != null && orderId.isNotEmpty) {
    router.go(AppRoutes.orderDetailPath(orderId));
    return;
  }

  final conversationId = payload['conversationId']?.trim();
  if (conversationId != null && conversationId.isNotEmpty) {
    router.go(AppRoutes.chatPath(conversationId));
    return;
  }

  final screen = payload['screen']?.trim().toLowerCase();
  switch (screen) {
    case 'orders':
      router.go(AppRoutes.orders);
    case 'messages':
      router.go(AppRoutes.messages);
    case 'home':
    default:
      router.go(AppRoutes.home);
  }
}

Future<void> initializeCustomerPushNotifications(
  WidgetRef ref,
  GoRouter router,
) async {
  if (!AppConfig.useApi) return;

  final ready = await PushNotificationService.instance.initialize(
    onTap: (payload) => handleCustomerPushNavigation(router, payload),
  );
  if (!ready) return;

  final token = PushNotificationService.instance.currentToken;
  if (token != null && token.isNotEmpty) {
    await ref.read(deviceTokenRepositoryProvider).registerToken(token);
  }
}

Future<void> unregisterCustomerPushNotifications(WidgetRef ref) async {
  final token = PushNotificationService.instance.currentToken;
  if (token != null && token.isNotEmpty && AppConfig.useApi) {
    try {
      await ref.read(deviceTokenRepositoryProvider).unregisterToken(token);
    } on Object {
      // Local logout should continue even if unregister fails.
    }
  }
  await PushNotificationService.instance.clearTokenRegistration();
}
