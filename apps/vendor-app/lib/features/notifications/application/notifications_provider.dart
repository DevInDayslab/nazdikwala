import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/notifications/notification_deep_link.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../data/device_token_repository.dart';

final deviceTokenRepositoryProvider = Provider<DeviceTokenRepository>((ref) {
  return DeviceTokenRepository(ref.watch(apiClientProvider));
});

final vendorNotificationOrderIdProvider =
    NotifierProvider<VendorNotificationOrderIdNotifier, String?>(
  VendorNotificationOrderIdNotifier.new,
);

class VendorNotificationOrderIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setOrderId(String? orderId) => state = orderId;
}

Future<void> initializeVendorPushNotifications(WidgetRef ref) async {
  if (!AppConfig.useApi) return;

  await PushNotificationService.instance.initialize(
    onTap: (payload) {
      final orderId = NotificationDeepLink.orderIdFromPayload(payload);
      if (orderId != null) {
        ref.read(vendorNotificationOrderIdProvider.notifier).setOrderId(orderId);
      }
    },
  );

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
    } catch (_) {}
  }
  await PushNotificationService.instance.clearTokenRegistration();
}
