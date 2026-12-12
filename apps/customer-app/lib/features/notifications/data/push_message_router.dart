import '../../../core/routing/routes.dart';

/// Maps FCM data payloads to in-app routes.
abstract final class PushMessageRouter {
  static String routeForData(Map<String, String> data) {
    final orderId = data['orderId'];
    if (orderId != null && orderId.isNotEmpty) {
      return AppRoutes.orderDetailPath(orderId);
    }
    final conversationId = data['conversationId'];
    if (conversationId != null && conversationId.isNotEmpty) {
      return AppRoutes.chatPath(conversationId);
    }
    final ticketId = data['ticketId'];
    if (ticketId != null && ticketId.isNotEmpty) {
      return AppRoutes.ticketDetailPath(ticketId);
    }
    return AppRoutes.profileInbox;
  }
}
