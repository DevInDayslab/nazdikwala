import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

class InboxNotification {
  const InboxNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.orderId,
    this.readAt,
    this.createdAt,
  });

  factory InboxNotification.fromJson(Map<String, dynamic> json) {
    return InboxNotification(
      id: json['id'] as String,
      type: json['type'] as String? ?? 'SYSTEM',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      orderId: (json['data'] as Map?)?['orderId'] as String?,
      readAt: json['readAt'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  final String id;
  final String type;
  final String title;
  final String body;

  /// The order this alert is about, when it is about one.
  final String? orderId;
  final String? readAt;
  final String? createdAt;

  InboxNotification copyWith({
    String? id,
    String? type,
    String? title,
    String? body,
    String? orderId,
    String? readAt,
    String? createdAt,
  }) {
    return InboxNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      orderId: orderId ?? this.orderId,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class NotificationsRepository {
  NotificationsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<InboxNotification>> listInbox() async {
    final body = await _apiClient.getJson('/v1/notifications');
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => InboxNotification.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> markRead(String notificationId) async {
    await _apiClient.postJson('/v1/notifications/$notificationId/read');
  }
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  return NotificationsRepository(ref.watch(apiClientProvider));
});

final notificationInboxProvider =
    AsyncNotifierProvider.autoDispose<
      NotificationInboxNotifier,
      List<InboxNotification>
    >(NotificationInboxNotifier.new);

class NotificationInboxNotifier extends AsyncNotifier<List<InboxNotification>> {
  @override
  Future<List<InboxNotification>> build() {
    return ref.watch(notificationsRepositoryProvider).listInbox();
  }

  Future<void> markRead(String notificationId) async {
    try {
      await ref.read(notificationsRepositoryProvider).markRead(notificationId);
      final items = state.value;
      if (items == null) {
        return;
      }
      final readAt = DateTime.now().toUtc().toIso8601String();
      state = AsyncData([
        for (final item in items)
          if (item.id == notificationId)
            item.copyWith(readAt: readAt)
          else
            item,
      ]);
    } on Object {
      // Best-effort; unread state stays until the next successful tap or refresh.
    }
  }
}
