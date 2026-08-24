import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../data/messages_repository_impl.dart';
import '../domain/message_thread.dart';
import '../domain/vendor_conversation.dart';

final vendorMessagesRepositoryProvider = Provider<VendorMessagesRepositoryImpl>(
  (ref) => VendorMessagesRepositoryImpl(ref.watch(apiClientProvider)),
);

class VendorMessagesState {
  const VendorMessagesState({
    this.threads = const [],
    this.conversationsById = const {},
  });

  final List<MessageThread> threads;
  final Map<String, VendorConversation> conversationsById;

  VendorMessagesState copyWith({
    List<MessageThread>? threads,
    Map<String, VendorConversation>? conversationsById,
  }) {
    return VendorMessagesState(
      threads: threads ?? this.threads,
      conversationsById: conversationsById ?? this.conversationsById,
    );
  }
}

final vendorMessagesProvider =
    AsyncNotifierProvider<VendorMessagesNotifier, VendorMessagesState>(
  VendorMessagesNotifier.new,
);

class VendorMessagesNotifier extends AsyncNotifier<VendorMessagesState> {
  @override
  Future<VendorMessagesState> build() async {
    if (!AppConfig.useApi) {
      return const VendorMessagesState(
        threads: MessageThreadPreviewData.threads,
      );
    }
    return _loadThreads();
  }

  Future<VendorMessagesState> _loadThreads() async {
    final threads = await ref.read(vendorMessagesRepositoryProvider).listThreads();
    return VendorMessagesState(threads: threads);
  }

  Future<void> refresh() async {
    if (!AppConfig.useApi) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_loadThreads);
  }

  Future<VendorConversation> loadConversation(String conversationId) async {
    if (!AppConfig.useApi) {
      final thread = state.value?.threads
          .where((entry) => entry.id == conversationId)
          .firstOrNull;
      if (thread == null) {
        throw StateError('Conversation not found');
      }
      return VendorConversationPreviewData.fromThread(thread);
    }

    final current = state.value ?? const VendorMessagesState();
    final cached = current.conversationsById[conversationId];
    if (cached != null) return cached;

    final conversation = await ref
        .read(vendorMessagesRepositoryProvider)
        .loadConversation(conversationId);
    final conversationsById = Map<String, VendorConversation>.from(
      current.conversationsById,
    );
    conversationsById[conversationId] = conversation;
    state = AsyncData(current.copyWith(conversationsById: conversationsById));
    return conversation;
  }

  Future<void> markRead(String conversationId) async {
    if (!AppConfig.useApi) return;
    await ref.read(vendorMessagesRepositoryProvider).markRead(conversationId);
    await refresh();
  }

  Future<VendorChatMessage> sendMessage(
    String conversationId,
    String body,
  ) async {
    if (!AppConfig.useApi) {
      final now = DateTime.now();
      final hour = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
      final minute = now.minute.toString().padLeft(2, '0');
      final period = now.hour >= 12 ? 'PM' : 'AM';
      return VendorChatMessage(
        id: 'local-${now.millisecondsSinceEpoch}',
        sender: VendorChatSender.vendor,
        text: body,
        timeLabel: '$hour:$minute $period',
        isRead: false,
      );
    }

    final message = await ref
        .read(vendorMessagesRepositoryProvider)
        .sendMessage(conversationId, body);

    final current = state.value ?? const VendorMessagesState();
    final conversation = current.conversationsById[conversationId];
    if (conversation != null) {
      final conversationsById = Map<String, VendorConversation>.from(
        current.conversationsById,
      );
      conversationsById[conversationId] = conversation.copyWith(
        messages: [...conversation.messages, message],
      );
      state = AsyncData(current.copyWith(conversationsById: conversationsById));
    }
    await refresh();
    return message;
  }
}
