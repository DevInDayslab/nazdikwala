import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/notifications/notification_deep_link.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../../core/routing/app_router.dart';
import '../data/device_token_repository.dart';
import '../domain/app_notification.dart';
import '../data/notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  return NotificationsRepository(ref.watch(apiClientProvider));
});

final deviceTokenRepositoryProvider = Provider<DeviceTokenRepository>((ref) {
  return DeviceTokenRepository(ref.watch(apiClientProvider));
});

final unreadNotificationsCountProvider = FutureProvider<int>((ref) async {
  if (!AppConfig.useApi) return 0;
  return ref.watch(notificationsRepositoryProvider).unreadCount();
});

class NotificationsController extends Notifier<AsyncValue<List<AppNotification>>> {
  String? _nextCursor;
  bool _loadingMore = false;

  @override
  AsyncValue<List<AppNotification>> build() {
    if (!AppConfig.useApi) {
      return const AsyncData([]);
    }
    _loadInitial();
    return const AsyncLoading();
  }

  Future<void> _loadInitial() async {
    try {
      final page = await ref.read(notificationsRepositoryProvider).list();
      _nextCursor = page.nextCursor;
      state = AsyncData(page.items);
      ref.invalidate(unreadNotificationsCountProvider);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> refresh() => _loadInitial();

  Future<void> loadMore() async {
    if (_loadingMore || _nextCursor == null) return;
    _loadingMore = true;
    try {
      final page = await ref
          .read(notificationsRepositoryProvider)
          .list(cursor: _nextCursor);
      _nextCursor = page.nextCursor;
      final current = state.asData?.value ?? [];
      state = AsyncData([...current, ...page.items]);
    } finally {
      _loadingMore = false;
    }
  }

  Future<void> markRead(String notificationId) async {
    await ref.read(notificationsRepositoryProvider).markRead(notificationId);
    final current = state.asData?.value ?? [];
    state = AsyncData(
      current
          .map(
            (item) => item.id == notificationId
                ? AppNotification(
                    id: item.id,
                    type: item.type,
                    title: item.title,
                    body: item.body,
                    createdAt: item.createdAt,
                    data: item.data,
                    readAt: DateTime.now(),
                  )
                : item,
          )
          .toList(),
    );
    ref.invalidate(unreadNotificationsCountProvider);
  }

  Future<void> markAllRead() async {
    await ref.read(notificationsRepositoryProvider).markAllRead();
    final current = state.asData?.value ?? [];
    state = AsyncData(
      current
          .map(
            (item) => AppNotification(
              id: item.id,
              type: item.type,
              title: item.title,
              body: item.body,
              createdAt: item.createdAt,
              data: item.data,
              readAt: item.readAt ?? DateTime.now(),
            ),
          )
          .toList(),
    );
    ref.invalidate(unreadNotificationsCountProvider);
  }

  Future<void> delete(String notificationId) async {
    await ref.read(notificationsRepositoryProvider).delete(notificationId);
    final current = state.asData?.value ?? [];
    state = AsyncData(
      current.where((item) => item.id != notificationId).toList(),
    );
    ref.invalidate(unreadNotificationsCountProvider);
  }
}

final notificationsControllerProvider = NotifierProvider<
    NotificationsController, AsyncValue<List<AppNotification>>>(
  NotificationsController.new,
);

Future<void> initializePushNotifications(WidgetRef ref) async {
  if (!AppConfig.useApi) return;

  await PushNotificationService.instance.initialize(
    onTap: (payload) {
      final route = NotificationDeepLink.routeForPayload(payload);
      if (route == null) return;
      rootNavigatorKey.currentContext?.go(route);
    },
  );

  final token = PushNotificationService.instance.currentToken;
  if (token != null && token.isNotEmpty) {
    await ref.read(deviceTokenRepositoryProvider).registerToken(token);
  }
}

Future<void> unregisterPushNotifications(WidgetRef ref) async {
  final token = PushNotificationService.instance.currentToken;
  if (token != null && token.isNotEmpty && AppConfig.useApi) {
    try {
      await ref.read(deviceTokenRepositoryProvider).unregisterToken(token);
    } catch (_) {
      // Local logout should continue even if unregister fails.
    }
  }
  await PushNotificationService.instance.clearTokenRegistration();
}
