import '../../../core/network/api_client.dart';
import '../domain/app_notification.dart';

class NotificationsRepository {
  NotificationsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<NotificationsPage> list({String? cursor}) async {
    final body = await _apiClient.getJson(
      '/v1/notifications',
      queryParameters: {
        'limit': 20,
        if (cursor != null) 'cursor': cursor,
      },
    );

    final rows = body['data'] as List<dynamic>? ?? [];
    return NotificationsPage(
      items: rows
          .whereType<Map>()
          .map((row) => AppNotification.fromJson(Map<String, dynamic>.from(row)))
          .toList(),
      nextCursor: body['nextCursor'] as String?,
    );
  }

  Future<int> unreadCount() async {
    final body = await _apiClient.getJson('/v1/notifications/unread-count');
    return (body['count'] as num?)?.toInt() ?? 0;
  }

  Future<void> markRead(String notificationId) async {
    await _apiClient.postJson('/v1/notifications/$notificationId/read');
  }

  Future<void> markAllRead() async {
    await _apiClient.postJson('/v1/notifications/read-all');
  }

  Future<void> delete(String notificationId) async {
    await _apiClient.deleteJson('/v1/notifications/$notificationId');
  }
}
