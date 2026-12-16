import '../../marketplace/data/listing_models.dart';

abstract class MessagesRepository {
  Future<List<ApiConversationSummary>> listConversations();

  Future<ApiConversationDetail> getOrCreateConversation({
    String? vendorId,
    String? orderId,
  });

  Future<ApiConversationDetail> getConversation(String conversationId);

  Future<List<ApiChatMessage>> listMessages(String conversationId);

  Future<ApiChatMessage> sendMessage(String conversationId, String body);

  Future<void> markRead(String conversationId);

  /// Blocks the shop in this conversation and notifies moderation.
  Future<void> blockConversation(String conversationId);
}

class ApiConversationSummary {
  const ApiConversationSummary({
    required this.id,
    required this.vendorId,
    required this.vendorName,
    this.vendorImageUrl,
    this.orderId,
    this.orderNumber,
    required this.lastMessagePreview,
    this.lastMessageAt,
    required this.timeLabel,
    required this.unreadCount,
    required this.isRead,
    required this.kind,
    this.peerIsOnline = false,
    this.shopIsOpen = true,
    this.vendorPhone,
    this.peerUserId,
    this.listing,
    this.canSend = true,
    this.blockedByMe = false,
    this.peerDetails,
  });

  final String id;
  final String vendorId;
  final String vendorName;
  final String? vendorImageUrl;
  final String? orderId;
  final String? orderNumber;
  final String lastMessagePreview;
  final String? lastMessageAt;
  final String timeLabel;
  final int unreadCount;
  final bool isRead;
  final String kind;
  final bool peerIsOnline;
  final bool shopIsOpen;
  final String? vendorPhone;
  final String? peerUserId;
  final ListingSummary? listing;
  final bool canSend;
  final bool blockedByMe;
  final String? peerDetails;
}

class ApiConversationDetail {
  const ApiConversationDetail({
    required this.id,
    required this.vendorId,
    required this.vendorName,
    this.vendorImageUrl,
    this.orderId,
    this.orderNumber,
    required this.kind,
    this.peerIsOnline = false,
    this.shopIsOpen = true,
    this.vendorPhone,
    this.peerUserId,
    this.listing,
    this.canSend = true,
    this.blockedByMe = false,
    this.peerDetails,
  });

  final String id;
  final String vendorId;
  final String vendorName;
  final String? vendorImageUrl;
  final String? orderId;
  final String? orderNumber;
  final String kind;
  final bool peerIsOnline;
  final bool shopIsOpen;
  final String? vendorPhone;
  final String? peerUserId;
  final ListingSummary? listing;
  final bool canSend;
  final bool blockedByMe;
  final String? peerDetails;
}

class ApiChatMessage {
  const ApiChatMessage({
    required this.id,
    required this.senderRole,
    required this.body,
    required this.createdAt,
    required this.timeLabel,
    required this.isRead,
    this.mediaUrl,
    this.listing,
  });

  final String id;
  final String senderRole;
  final String body;
  final String createdAt;
  final String timeLabel;
  final bool isRead;
  final String? mediaUrl;
  final ListingSummary? listing;
}
