import '../../../core/network/api_client.dart';
import '../../marketplace/data/listing_models.dart';
import '../repository/messages_repository.dart';

class MessagesRepositoryImpl implements MessagesRepository {
  MessagesRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<ApiConversationSummary>> listConversations() async {
    final body = await _apiClient.getJson(
      '/v1/conversations',
      queryParameters: {'include': 'p2p'},
    );
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => _toConversationSummary(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<ApiConversationDetail> getOrCreateConversation({
    String? vendorId,
    String? orderId,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/conversations',
      body: {'vendorId': ?vendorId, 'orderId': ?orderId},
    );
    return _toConversationDetail(body);
  }

  @override
  Future<ApiConversationDetail> getConversation(String conversationId) async {
    final body = await _apiClient.getJson('/v1/conversations/$conversationId');
    return _toConversationDetail(body);
  }

  @override
  Future<List<ApiChatMessage>> listMessages(String conversationId) async {
    final body = await _apiClient.getJson(
      '/v1/conversations/$conversationId/messages',
    );
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => _toChatMessage(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<ApiChatMessage> sendMessage(String conversationId, String body) async {
    final response = await _apiClient.postJson(
      '/v1/conversations/$conversationId/messages',
      body: {'body': body},
    );
    return _toChatMessage(response);
  }

  @override
  Future<void> markRead(String conversationId) async {
    await _apiClient.postJson('/v1/conversations/$conversationId/read');
  }

  @override
  Future<void> blockConversation(String conversationId) async {
    await _apiClient.postJson('/v1/conversations/$conversationId/block');
  }

  ApiConversationSummary _toConversationSummary(Map<String, dynamic> json) {
    return ApiConversationSummary(
      id: json['id'] as String,
      vendorId: json['vendorId'] as String,
      vendorName: json['vendorName'] as String? ?? 'Shop',
      vendorImageUrl: json['vendorImageUrl'] as String?,
      orderId: json['orderId'] as String?,
      orderNumber: json['orderNumber'] as String?,
      lastMessagePreview: json['lastMessagePreview'] as String? ?? '',
      lastMessageAt: json['lastMessageAt'] as String?,
      timeLabel: json['timeLabel'] as String? ?? '',
      unreadCount: json['unreadCount'] as int? ?? 0,
      isRead: json['isRead'] as bool? ?? true,
      kind: json['kind'] as String? ?? 'SELLER',
      peerIsOnline: json['peerIsOnline'] as bool? ?? false,
      shopIsOpen: json['shopIsOpen'] as bool? ?? true,
      vendorPhone: json['vendorPhone'] as String?,
      peerUserId: json['peerUserId'] as String?,
      listing: ListingSummary.fromJson(json['listing']),
      canSend: json['canSend'] as bool? ?? true,
      blockedByMe: json['blockedByMe'] as bool? ?? false,
      peerDetails: json['peerDetails'] as String?,
    );
  }

  ApiConversationDetail _toConversationDetail(Map<String, dynamic> json) {
    return ApiConversationDetail(
      id: json['id'] as String,
      vendorId: json['vendorId'] as String,
      vendorName: json['vendorName'] as String? ?? 'Shop',
      vendorImageUrl: json['vendorImageUrl'] as String?,
      orderId: json['orderId'] as String?,
      orderNumber: json['orderNumber'] as String?,
      kind: json['kind'] as String? ?? 'SELLER',
      peerIsOnline: json['peerIsOnline'] as bool? ?? false,
      shopIsOpen: json['shopIsOpen'] as bool? ?? true,
      vendorPhone: json['vendorPhone'] as String?,
      peerUserId: json['peerUserId'] as String?,
      listing: ListingSummary.fromJson(json['listing']),
      canSend: json['canSend'] as bool? ?? true,
      blockedByMe: json['blockedByMe'] as bool? ?? false,
      peerDetails: json['peerDetails'] as String?,
    );
  }

  ApiChatMessage _toChatMessage(Map<String, dynamic> json) {
    return ApiChatMessage(
      id: json['id'] as String,
      senderRole: json['senderRole'] as String? ?? 'CUSTOMER',
      body: json['body'] as String? ?? '',
      createdAt: json['createdAt'] as String? ?? '',
      timeLabel: json['timeLabel'] as String? ?? '',
      isRead: json['isRead'] as bool? ?? false,
      mediaUrl: json['mediaUrl'] as String?,
      listing: ListingSummary.fromJson(json['listing']),
    );
  }
}
