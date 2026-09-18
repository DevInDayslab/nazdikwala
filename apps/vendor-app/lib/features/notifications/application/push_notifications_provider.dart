import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../../core/notifications/vendor_push_navigation.dart';
import '../data/device_token_repository.dart';

Future<void> initializeVendorPushNotifications(WidgetRef ref) async {
  if (!AppConfig.useApi) return;

  final ready = await PushNotificationService.instance.initialize(
    onTap: (payload) => VendorPushNavigation.onTap?.call(payload),
    onForeground: (payload) => VendorPushNavigation.onForeground?.call(payload),
  );
  if (!ready) return;

  final token = PushNotificationService.instance.currentToken;
  if (token != null && token.isNotEmpty) {
    await ref.read(deviceTokenRepositoryProvider).registerToken(token);
  }
}

Future<void> unregisterVendorPushNotifications(WidgetRef ref) async {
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
