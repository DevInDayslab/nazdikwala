import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/messages_mock_data.dart';
import '../data/messages_models.dart';

final messagesProvider = NotifierProvider<MessagesNotifier, MessagesState>(
  MessagesNotifier.new,
);

class MessagesNotifier extends Notifier<MessagesState> {
  @override
  MessagesState build() {
    ref.keepAlive();
    return MessagesState(
      conversations: MessagesMockData.conversations,
      threads: Map<String, List<ChatMessage>>.from(
        MessagesMockData.initialThreads,
      ),
    );
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void markConversationRead(String conversationId) {
    final conversations = state.conversations
        .map(
          (conversation) => conversation.id == conversationId
              ? conversation.copyWith(isRead: true)
              : conversation,
        )
        .toList();
    state = state.copyWith(conversations: conversations);
  }

  void sendMessage(String conversationId, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }

    final conversation = state.conversationById(conversationId);
    if (conversation == null || !conversation.allowsReply) {
      return;
    }

    final message = ChatMessage(
      id: 'local-${DateTime.now().millisecondsSinceEpoch}',
      sender: MessageSender.customer,
      text: trimmed,
      timestamp: DateTime.now(),
    );

    final threads = Map<String, List<ChatMessage>>.from(state.threads);
    final existing = List<ChatMessage>.from(
      threads[conversationId] ?? const [],
    );
    existing.add(message);
    threads[conversationId] = existing;

    final conversations = state.conversations
        .map(
          (entry) => entry.id == conversationId
              ? entry.copyWith(
                  lastMessagePreview: trimmed,
                  timeLabel: 'now',
                  isRead: true,
                )
              : entry,
        )
        .toList();

    state = state.copyWith(
      conversations: conversations,
      threads: threads,
    );
  }

  String conversationIdForShop(String shopId) {
    for (final conversation in state.conversations) {
      if (conversation.shopId == shopId) {
        return conversation.id;
      }
    }
    return shopId;
  }

  String conversationIdForOrder(String orderId) {
    return switch (orderId) {
      'order-ac' => 'order-update',
      _ => 'order-update',
    };
  }
}
