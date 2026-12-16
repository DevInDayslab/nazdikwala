import 'package:flutter/material.dart';

import '../../marketplace/data/listing_models.dart';
import 'messages_formatters.dart';

enum ConversationKind { orderUpdate, seller, support, buySell }

enum MessageSender { customer, seller, system }

class Conversation {
  const Conversation({
    required this.id,
    required this.title,
    required this.lastMessagePreview,
    required this.timeLabel,
    required this.kind,
    this.imageUrl,
    this.avatarColor,
    this.avatarIcon,
    this.iconColor,
    this.shopId,
    this.replyTimeLabel,
    this.isRead = true,
    this.unreadCount = 0,
    this.isOnline = false,
    this.shopIsOpen = true,
    this.lastMessageAt,
    this.peerPhone,
    this.orderId,
    this.peerUserId,
    this.listing,
    this.canSend = true,
    this.blockedByMe = false,
    this.peerDetails,
  });

  /// Buy & Sell threads only: the other person and the item being discussed.
  final String? peerUserId;
  final ListingSummary? listing;
  final bool canSend;
  final bool blockedByMe;

  /// Buy & Sell only: the other person's public facts.
  final String? peerDetails;

  final String id;
  final String title;
  final String lastMessagePreview;
  final String timeLabel;
  final ConversationKind kind;
  final String? imageUrl;
  final Color? avatarColor;
  final IconData? avatarIcon;
  final Color? iconColor;
  final String? shopId;
  final String? replyTimeLabel;
  final bool isRead;
  final int unreadCount;
  final bool isOnline;
  final bool shopIsOpen;
  final DateTime? lastMessageAt;
  final String? peerPhone;
  final String? orderId;

  bool get allowsReply =>
      kind == ConversationKind.seller ||
      kind == ConversationKind.support ||
      (kind == ConversationKind.buySell && canSend) ||
      (kind == ConversationKind.orderUpdate && shopId != null);

  bool get hasUnread => unreadCount > 0 || !isRead;

  String get presenceLabel {
    if (peerDetails case final details?) return details;
    if (kind != ConversationKind.seller) return '';
    if (isOnline) return 'Online';
    if (shopIsOpen) return 'Shop open';
    return 'Offline';
  }

  Conversation copyWith({
    String? lastMessagePreview,
    String? timeLabel,
    bool? isRead,
    int? unreadCount,
    bool? isOnline,
    bool? shopIsOpen,
    DateTime? lastMessageAt,
    String? peerPhone,
  }) {
    return Conversation(
      id: id,
      title: title,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      timeLabel: timeLabel ?? this.timeLabel,
      kind: kind,
      imageUrl: imageUrl,
      avatarColor: avatarColor,
      avatarIcon: avatarIcon,
      iconColor: iconColor,
      shopId: shopId,
      replyTimeLabel: replyTimeLabel,
      isRead: isRead ?? this.isRead,
      unreadCount: unreadCount ?? this.unreadCount,
      isOnline: isOnline ?? this.isOnline,
      shopIsOpen: shopIsOpen ?? this.shopIsOpen,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      peerPhone: peerPhone ?? this.peerPhone,
      orderId: orderId,
      peerUserId: peerUserId,
      listing: listing,
      canSend: canSend,
      blockedByMe: blockedByMe,
      peerDetails: peerDetails,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    this.isRead = false,
    this.mediaUrl,
    this.listing,
  });

  /// Set on an inquiry card: the item the buyer asked about.
  final ListingSummary? listing;
  final String id;
  final MessageSender sender;
  final String text;
  final DateTime timestamp;
  final bool isRead;
  final String? mediaUrl;

  ChatMessage copyWith({
    String? id,
    MessageSender? sender,
    String? text,
    DateTime? timestamp,
    bool? isRead,
    String? mediaUrl,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      listing: listing,
    );
  }
}

const shopChatPlaceholderPrefix = 'shop-';

bool isShopChatPlaceholderId(String conversationId) {
  return conversationId.startsWith(shopChatPlaceholderPrefix);
}

String shopChatPlaceholderId(String shopId) =>
    '$shopChatPlaceholderPrefix$shopId';

String shopIdFromChatPlaceholder(String conversationId) {
  return conversationId.substring(shopChatPlaceholderPrefix.length);
}

class ShopChatLaunchHint {
  const ShopChatLaunchHint({
    required this.shopId,
    required this.title,
    this.imageUrl,
    this.phone,
    this.shopIsOpen = true,
  });

  final String shopId;
  final String title;
  final String? imageUrl;
  final String? phone;
  final bool shopIsOpen;

  Conversation toPlaceholderConversation({required String conversationId}) {
    return Conversation(
      id: conversationId,
      title: title,
      lastMessagePreview: '',
      timeLabel: '',
      kind: ConversationKind.seller,
      imageUrl: imageUrl,
      shopId: shopId,
      peerPhone: phone,
      shopIsOpen: shopIsOpen,
    );
  }
}

enum MessagesFilter {
  all('All'),
  shops('Shops'),
  buySell('Buy & Sell');

  const MessagesFilter(this.label);

  final String label;

  bool matches(ConversationKind kind) {
    return switch (this) {
      MessagesFilter.all => true,
      MessagesFilter.shops => kind != ConversationKind.buySell,
      MessagesFilter.buySell => kind == ConversationKind.buySell,
    };
  }
}

class MessagesState {
  const MessagesState({
    required this.conversations,
    required this.threads,
    this.searchQuery = '',
    this.activeFilter = MessagesFilter.all,
  });

  final List<Conversation> conversations;
  final Map<String, List<ChatMessage>> threads;
  final String searchQuery;
  final MessagesFilter activeFilter;

  MessagesState copyWith({
    List<Conversation>? conversations,
    Map<String, List<ChatMessage>>? threads,
    String? searchQuery,
    MessagesFilter? activeFilter,
  }) {
    return MessagesState(
      conversations: conversations ?? this.conversations,
      threads: threads ?? this.threads,
      searchQuery: searchQuery ?? this.searchQuery,
      activeFilter: activeFilter ?? this.activeFilter,
    );
  }

  int get unreadCount => conversations.fold(
    0,
    (sum, conversation) =>
        sum +
        (conversation.unreadCount > 0
            ? conversation.unreadCount
            : (conversation.hasUnread ? 1 : 0)),
  );

  int get unreadConversationCount =>
      conversations.where((conversation) => conversation.hasUnread).length;

  Conversation conversationWithThreadPreview(Conversation conversation) {
    final messages = threads[conversation.id];
    if (messages == null || messages.isEmpty) {
      return conversation;
    }
    final last = messages.last;
    final lastAt = last.timestamp;
    final convAt = conversation.lastMessageAt;
    if (convAt != null && convAt.isAfter(lastAt)) {
      return conversation;
    }
    return conversation.copyWith(
      lastMessagePreview: last.text,
      lastMessageAt: lastAt,
      timeLabel: MessagesFormatters.relativeListTime(lastAt),
    );
  }

  List<Conversation> get displayConversations {
    final withPreviews = conversations.map(conversationWithThreadPreview);
    final filtered = withPreviews.where((conversation) {
      if (!activeFilter.matches(conversation.kind)) {
        return false;
      }
      if (searchQuery.trim().isEmpty) {
        return true;
      }
      final query = searchQuery.trim().toLowerCase();
      return conversation.title.toLowerCase().contains(query) ||
          conversation.lastMessagePreview.toLowerCase().contains(query);
    }).toList();

    filtered.sort((a, b) {
      if (a.hasUnread != b.hasUnread) {
        return a.hasUnread ? -1 : 1;
      }
      final aTime = a.lastMessageAt;
      final bTime = b.lastMessageAt;
      if (aTime != null && bTime != null) {
        return bTime.compareTo(aTime);
      }
      if (aTime != null) return -1;
      if (bTime != null) return 1;
      return 0;
    });

    return filtered;
  }

  List<Conversation> get filteredConversations => displayConversations;

  Conversation? conversationById(String id) {
    for (final conversation in conversations) {
      if (conversation.id == id) {
        return conversation;
      }
    }
    return null;
  }

  Conversation? conversationForShop(String shopId) {
    for (final conversation in conversations) {
      if (conversation.shopId == shopId) {
        return conversation;
      }
    }
    return null;
  }

  List<ChatMessage> messagesFor(String conversationId) {
    return threads[conversationId] ?? const [];
  }
}
