import 'package:flutter/material.dart';

enum ConversationKind {
  orderUpdate,
  restockAlert,
  seller,
  support,
}

enum MessageSender {
  customer,
  seller,
  system,
}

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
  });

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

  bool get allowsReply =>
      kind == ConversationKind.seller || kind == ConversationKind.support;

  Conversation copyWith({
    String? lastMessagePreview,
    String? timeLabel,
    bool? isRead,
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
  });

  final String id;
  final MessageSender sender;
  final String text;
  final DateTime timestamp;
  final bool isRead;

  ChatMessage copyWith({bool? isRead}) {
    return ChatMessage(
      id: id,
      sender: sender,
      text: text,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
    );
  }
}

class MessagesState {
  const MessagesState({
    required this.conversations,
    required this.threads,
    this.searchQuery = '',
  });

  final List<Conversation> conversations;
  final Map<String, List<ChatMessage>> threads;
  final String searchQuery;

  MessagesState copyWith({
    List<Conversation>? conversations,
    Map<String, List<ChatMessage>>? threads,
    String? searchQuery,
  }) {
    return MessagesState(
      conversations: conversations ?? this.conversations,
      threads: threads ?? this.threads,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  List<Conversation> get filteredConversations {
    if (searchQuery.trim().isEmpty) {
      return conversations;
    }
    final query = searchQuery.trim().toLowerCase();
    return conversations.where((conversation) {
      return conversation.title.toLowerCase().contains(query) ||
          conversation.lastMessagePreview.toLowerCase().contains(query);
    }).toList();
  }

  Conversation? conversationById(String id) {
    for (final conversation in conversations) {
      if (conversation.id == id) {
        return conversation;
      }
    }
    return null;
  }

  List<ChatMessage> messagesFor(String conversationId) {
    return threads[conversationId] ?? const [];
  }
}
