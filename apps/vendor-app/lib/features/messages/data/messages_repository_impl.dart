import '../../../core/network/api_client.dart';
import '../domain/message_thread.dart';
import '../domain/vendor_conversation.dart';

class VendorMessagesRepositoryImpl {
  VendorMessagesRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  Future<List<MessageThread>> listThreads() async {
    final body = await _apiClient.getJson('/v1/vendors/me/conversations');
    final data = body['data'] as List<dynamic>? ?? [];
    return data.map((item) => _toThread(item as Map<String, dynamic>)).toList();
  }

  Future<VendorConversation> loadConversation(String conversationId) async {
    final results = await Future.wait([
      _apiClient.getJson('/v1/vendors/me/conversations/$conversationId'),
      _apiClient.getJson(
        '/v1/vendors/me/conversations/$conversationId/messages',
      ),
    ]);
    final detailBody = results[0];
    final messagesBody = results[1];
    final messages = (messagesBody['data'] as List<dynamic>? ?? [])
        .map((item) => _toMessage(item as Map<String, dynamic>))
        .toList();

    return VendorConversation(
      threadId: detailBody['id'] as String,
      customerName: detailBody['customerName'] as String? ?? 'Customer',
      initials: detailBody['customerInitials'] as String? ?? 'C',
      photoUrl: detailBody['customerImageUrl'] as String?,
      headerSubtitle: detailBody['orderNumber'] != null
          ? 'Order ${detailBody['orderNumber']}'
          : 'Customer chat',
      phoneE164: detailBody['customerPhone'] as String?,
      order: detailBody['orderNumber'] != null
          ? VendorConversationOrderContext(
              orderNumber: detailBody['orderNumber'] as String,
              itemCount: 1,
              totalLabel: '',
              statusLabel: 'Active',
            )
          : null,
      orderId: detailBody['orderId'] as String?,
      messages: messages,
    );
  }

  Future<VendorChatMessage> sendMessage(
    String conversationId,
    String body, {
    String? mediaAssetId,
  }) async {
    final response = await _apiClient.postJson(
      '/v1/vendors/me/conversations/$conversationId/messages',
      body: {
        if (body.trim().isNotEmpty) 'body': body.trim(),
        if (mediaAssetId != null) 'mediaAssetId': mediaAssetId,
      },
    );
    return _toMessage(response);
  }

  Future<void> markRead(String conversationId) async {
    await _apiClient.postJson(
      '/v1/vendors/me/conversations/$conversationId/read',
    );
  }

  Future<void> blockConversation(String conversationId) async {
    await _apiClient.postJson(
      '/v1/vendors/me/conversations/$conversationId/block',
    );
  }

  MessageThread _toThread(Map<String, dynamic> json) {
    final orderNumber = json['orderNumber'] as String?;
    return MessageThread(
      id: json['id'] as String,
      customerUserId: json['customerUserId'] as String?,
      title: json['customerName'] as String? ?? 'Customer',
      preview: json['lastMessagePreview'] as String? ?? '',
      timeLabel: json['timeLabel'] as String? ?? '',
      kind: MessageThreadKind.customerChat,
      initials: json['customerInitials'] as String?,
      photoUrl: json['customerImageUrl'] as String?,
      isUnread: json['isUnread'] as bool? ?? false,
      unreadCount: json['unreadCount'] as int? ?? 0,
      isOnline: json['peerIsOnline'] as bool? ?? false,
      tag: orderNumber != null
          ? MessageThreadTag(
              label: 'Order $orderNumber',
              kind: MessageThreadTagKind.order,
            )
          : null,
    );
  }

  VendorChatMessage _toMessage(Map<String, dynamic> json) {
    final senderRole = json['senderRole'] as String? ?? 'CUSTOMER';
    return VendorChatMessage(
      id: json['id'] as String,
      sender: switch (senderRole) {
        'VENDOR' => VendorChatSender.vendor,
        'SYSTEM' => VendorChatSender.system,
        _ => VendorChatSender.customer,
      },
      text: json['body'] as String? ?? '',
      timeLabel: json['timeLabel'] as String? ?? '',
      isRead: json['isRead'] as bool? ?? false,
      mediaUrl: json['mediaUrl'] as String?,
    );
  }
}
