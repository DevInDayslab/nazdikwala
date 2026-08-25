import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../data/messages_mock_data.dart';
import '../data/messages_models.dart';
import '../repository/messages_repository.dart';
import 'messages_repository_provider.dart';

final messagesProvider = AsyncNotifierProvider<MessagesNotifier, MessagesState>(
  MessagesNotifier.new,
);

class MessagesNotifier extends AsyncNotifier<MessagesState> {
  @override
  Future<MessagesState> build() async {
    ref.keepAlive();
    if (!AppConfig.useApi) {
      return MessagesState(
        conversations: MessagesMockData.conversations,
        threads: Map<String, List<ChatMessage>>.from(
          MessagesMockData.initialThreads,
        ),
      );
    }
    return _loadFromApi();
  }

  Future<MessagesState> _loadFromApi() async {
    final repository = ref.read(messagesRepositoryProvider);
    final summaries = await repository.listConversations();
    final conversations = summaries.map(_mapConversation).toList();
    return MessagesState(
      conversations: conversations,
      threads: const {},
    );
  }

  Future<void> refresh() async {
    if (!AppConfig.useApi) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_loadFromApi);
  }

  void setSearchQuery(String query) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(searchQuery: query));
  }

  void setFilter(MessagesFilter filter) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(activeFilter: filter));
  }

  Future<void> ensureConversationLoaded(String conversationId) async {
    if (!AppConfig.useApi) return;
    final current = state.value;
    if (current == null) return;
    if (current.threads.containsKey(conversationId)) return;

    final repository = ref.read(messagesRepositoryProvider);
    final messages = await repository.listMessages(conversationId);
    final threads = Map<String, List<ChatMessage>>.from(current.threads);
    threads[conversationId] = messages.map(_mapMessage).toList();
    state = AsyncData(current.copyWith(threads: threads));
  }

  Future<void> markConversationRead(String conversationId) async {
    final current = state.value;
    if (current == null) return;

    if (AppConfig.useApi) {
      try {
        await ref.read(messagesRepositoryProvider).markRead(conversationId);
      } catch (_) {
        return;
      }
    }

    final conversations = current.conversations
        .map(
          (conversation) => conversation.id == conversationId
              ? conversation.copyWith(isRead: true)
              : conversation,
        )
        .toList();

    final threads = Map<String, List<ChatMessage>>.from(current.threads);
    final messages = threads[conversationId];
    if (messages != null) {
      threads[conversationId] = messages
          .map((message) => message.copyWith(isRead: true))
          .toList();
    }

    state = AsyncData(
      current.copyWith(
        conversations: conversations,
        threads: threads,
      ),
    );
  }

  Future<void> sendMessage(String conversationId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final current = state.value;
    if (current == null) return;

    final conversation = current.conversationById(conversationId);
    if (conversation == null || !conversation.allowsReply) return;

    if (AppConfig.useApi) {
      final repository = ref.read(messagesRepositoryProvider);
      final sent = await repository.sendMessage(conversationId, trimmed);
      final message = _mapMessage(sent);
      final threads = Map<String, List<ChatMessage>>.from(current.threads);
      final existing = List<ChatMessage>.from(
        threads[conversationId] ?? const [],
      );
      existing.add(message);
      threads[conversationId] = existing;

      final conversations = current.conversations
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

      state = AsyncData(
        current.copyWith(
          conversations: conversations,
          threads: threads,
        ),
      );
      return;
    }

    final message = ChatMessage(
      id: 'local-${DateTime.now().millisecondsSinceEpoch}',
      sender: MessageSender.customer,
      text: trimmed,
      timestamp: DateTime.now(),
      isRead: true,
    );

    final threads = Map<String, List<ChatMessage>>.from(current.threads);
    final existing = List<ChatMessage>.from(
      threads[conversationId] ?? const [],
    );
    existing.add(message);
    threads[conversationId] = existing;

    final conversations = current.conversations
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

    state = AsyncData(
      current.copyWith(
        conversations: conversations,
        threads: threads,
      ),
    );
  }

  Future<String> openShopConversation(String vendorId) async {
    if (!AppConfig.useApi) {
      return conversationIdForShop(vendorId);
    }

    final detail = await ref
        .read(messagesRepositoryProvider)
        .getOrCreateConversation(vendorId: vendorId);
    await refresh();
    return detail.id;
  }

  Future<String> openOrderConversation({
    String? vendorId,
    String? orderId,
  }) async {
    if (!AppConfig.useApi) {
      return conversationIdForOrder(orderId ?? '');
    }

    final detail = await ref
        .read(messagesRepositoryProvider)
        .getOrCreateConversation(
          vendorId: vendorId,
          orderId: orderId,
        );
    await refresh();
    return detail.id;
  }

  String conversationIdForShop(String shopId) {
    final current = state.value;
    if (current == null) return shopId;
    for (final conversation in current.conversations) {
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

  Conversation _mapConversation(ApiConversationSummary summary) {
    final kind = switch (summary.kind) {
      'ORDER' => ConversationKind.orderUpdate,
      'SUPPORT' => ConversationKind.support,
      _ => ConversationKind.seller,
    };

    return Conversation(
      id: summary.id,
      title: summary.vendorName,
      lastMessagePreview: summary.lastMessagePreview,
      timeLabel: summary.timeLabel,
      kind: kind,
      imageUrl: summary.vendorImageUrl,
      shopId: summary.vendorId,
      isRead: summary.isRead,
    );
  }

  ChatMessage _mapMessage(ApiChatMessage message) {
    final sender = switch (message.senderRole) {
      'VENDOR' => MessageSender.seller,
      'SYSTEM' => MessageSender.system,
      _ => MessageSender.customer,
    };

    return ChatMessage(
      id: message.id,
      sender: sender,
      text: message.body,
      timestamp: DateTime.tryParse(message.createdAt) ?? DateTime.now(),
      isRead: message.isRead,
    );
  }
}
