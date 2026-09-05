import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

class InboxNotification {
  const InboxNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.readAt,
    this.createdAt,
  });

  factory InboxNotification.fromJson(Map<String, dynamic> json) {
    return InboxNotification(
      id: json['id'] as String,
      type: json['type'] as String? ?? 'SYSTEM',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      readAt: json['readAt'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  final String id;
  final String type;
  final String title;
  final String body;
  final String? readAt;
  final String? createdAt;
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
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  return NotificationsRepository(ref.watch(apiClientProvider));
});

final notificationInboxProvider =
    FutureProvider<List<InboxNotification>>((ref) {
  return ref.watch(notificationsRepositoryProvider).listInbox();
});
