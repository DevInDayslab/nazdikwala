import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/chat_sse_client.dart';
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

  int get totalUnread =>
      threads.fold(0, (sum, thread) => sum + thread.unreadCount);
}

final vendorMessagesProvider =
    AsyncNotifierProvider<VendorMessagesNotifier, VendorMessagesState>(
      VendorMessagesNotifier.new,
    );

final vendorMessagesUnreadBadgeProvider = Provider<int>((ref) {
  return ref.watch(vendorMessagesProvider).value?.totalUnread ?? 0;
});

class VendorMessagesNotifier extends AsyncNotifier<VendorMessagesState> {
  ChatSseClient? _chatSse;
  ChatSseClient? _inboxSse;
  String? _watchingConversationId;
  var _inboxWatchActive = false;

  @override
  Future<VendorMessagesState> build() async {
    ref.onDispose(() {
      unawaited(_chatSse?.dispose());
      unawaited(_inboxSse?.dispose());
      _chatSse = null;
      _inboxSse = null;
    });

    if (!AppConfig.useApi) {
      return const VendorMessagesState(
        threads: MessageThreadPreviewData.threads,
      );
    }
    return _loadThreads();
  }

  Future<VendorMessagesState> _loadThreads() async {
    final threads = await ref
        .read(vendorMessagesRepositoryProvider)
        .listThreads();
    return VendorMessagesState(threads: threads);
  }

  Future<void> refresh() async {
    if (!AppConfig.useApi) return;
    final previous = state.value;
    state = await AsyncValue.guard(_loadThreads);
    final loaded = state.value;
    if (previous != null && loaded != null) {
      state = AsyncData(
        loaded.copyWith(conversationsById: previous.conversationsById),
      );
    }
  }

  Future<void> startInboxWatch() async {
    if (!AppConfig.useApi || _inboxWatchActive) return;
    _inboxWatchActive = true;
    final client = ChatSseClient(
      ref.read(tokenStorageProvider),
      availability: ref.read(apiAvailabilityProvider),
    );
    _inboxSse = client;
    await client.connect(
      path: '/v1/vendors/me/conversations/events',
      onEvent: (event) {
        if (!_inboxWatchActive) return;
        _handleRealtimeEvent(event, activeChatOnly: false);
      },
    );
  }

  Future<void> stopInboxWatch() async {
    _inboxWatchActive = false;
    final client = _inboxSse;
    _inboxSse = null;
    await client?.dispose();
  }

  Future<void> startLiveChat(String conversationId) async {
    if (!AppConfig.useApi) return;
    await stopLiveChat();
    _watchingConversationId = conversationId;

    final cached = state.value?.conversationsById[conversationId];
    if (cached == null) {
      await loadConversation(conversationId);
    } else {
      unawaited(loadConversation(conversationId, forceRefresh: true));
    }

    final client = ChatSseClient(
      ref.read(tokenStorageProvider),
      availability: ref.read(apiAvailabilityProvider),
    );
    _chatSse = client;
    unawaited(
      client.connect(
        path: '/v1/vendors/me/conversations/$conversationId/events',
        onEvent: (event) {
          if (_watchingConversationId != conversationId) return;
          _handleRealtimeEvent(event, activeChatOnly: true);
        },
      ),
    );
  }

  Future<void> stopLiveChat() async {
    _watchingConversationId = null;
    final client = _chatSse;
    _chatSse = null;
    await client?.dispose();
  }

  void _handleRealtimeEvent(
    Map<String, dynamic> event, {
    required bool activeChatOnly,
  }) {
    switch (event['type'] as String?) {
      case 'message.created':
        _handleMessageCreated(event, activeChatOnly: activeChatOnly);
      case 'presence.changed':
        _handlePresenceChanged(event);
      case 'conversation.read':
        _handleConversationRead(event);
      default:
        break;
    }
  }

  void _handleMessageCreated(
    Map<String, dynamic> event, {
    required bool activeChatOnly,
  }) {
    final conversationId = event['conversationId'] as String?;
    final messageJson = event['message'];
    if (conversationId == null || messageJson is! Map<String, dynamic>) {
      return;
    }

    final message = VendorChatMessage(
      id: messageJson['id'] as String? ?? '',
      sender: switch (messageJson['senderRole'] as String? ?? 'CUSTOMER') {
        'VENDOR' => VendorChatSender.vendor,
        'SYSTEM' => VendorChatSender.system,
        _ => VendorChatSender.customer,
      },
      text: messageJson['body'] as String? ?? '',
      timeLabel: messageJson['timeLabel'] as String? ?? '',
      isRead: messageJson['isRead'] as bool? ?? false,
      mediaUrl: messageJson['mediaUrl'] as String?,
    );
    if (message.id.isEmpty) return;

    final preview = event['preview'] as String? ?? message.text;
    ingestRemoteMessage(
      conversationId: conversationId,
      message: message,
      preview: preview,
      markThreadUnread:
          !activeChatOnly && message.sender != VendorChatSender.vendor,
    );
  }

  void _handlePresenceChanged(Map<String, dynamic> event) {
    if (event['subjectType'] != 'CUSTOMER') return;
    final customerUserId = event['subjectId'] as String?;
    final isOnline = event['isOnline'] as bool? ?? false;
    if (customerUserId == null) return;

    final current = state.value ?? const VendorMessagesState();
    final threads = current.threads.map((thread) {
      if (thread.customerUserId != customerUserId) return thread;
      return MessageThread(
        id: thread.id,
        customerUserId: thread.customerUserId,
        title: thread.title,
        preview: thread.preview,
        timeLabel: thread.timeLabel,
        kind: thread.kind,
        initials: thread.initials,
        photoUrl: thread.photoUrl,
        isUnread: thread.isUnread,
        unreadCount: thread.unreadCount,
        isOnline: isOnline,
        tag: thread.tag,
        isArchived: thread.isArchived,
      );
    }).toList();

    state = AsyncData(current.copyWith(threads: threads));
  }

  void _handleConversationRead(Map<String, dynamic> event) {
    final conversationId = event['conversationId'] as String?;
    if (conversationId == null) return;

    final current = state.value ?? const VendorMessagesState();

    if (event['readerRole'] == 'CUSTOMER') {
      final threads = current.threads.map((thread) {
        if (thread.id != conversationId) return thread;
        return MessageThread(
          id: thread.id,
          customerUserId: thread.customerUserId,
          title: thread.title,
          preview: thread.preview,
          timeLabel: thread.timeLabel,
          kind: thread.kind,
          initials: thread.initials,
          photoUrl: thread.photoUrl,
          isUnread: false,
          unreadCount: 0,
          isOnline: thread.isOnline,
          tag: thread.tag,
          isArchived: thread.isArchived,
        );
      }).toList();
      state = AsyncData(current.copyWith(threads: threads));
      return;
    }

    if (event['readerRole'] != 'VENDOR') return;

    final conversation = current.conversationsById[conversationId];
    if (conversation == null) return;

    final conversationsById = Map<String, VendorConversation>.from(
      current.conversationsById,
    );
    conversationsById[conversationId] = conversation.copyWith(
      messages: conversation.messages
          .map(
            (message) => message.sender == VendorChatSender.vendor
                ? VendorChatMessage(
                    id: message.id,
                    sender: message.sender,
                    text: message.text,
                    timeLabel: message.timeLabel,
                    isRead: true,
                    mediaUrl: message.mediaUrl,
                  )
                : message,
          )
          .toList(),
    );
    state = AsyncData(current.copyWith(conversationsById: conversationsById));
  }

  void ingestRemoteMessage({
    required String conversationId,
    required VendorChatMessage message,
    required String preview,
    required bool markThreadUnread,
  }) {
    final current = state.value ?? const VendorMessagesState();
    final conversationsById = Map<String, VendorConversation>.from(
      current.conversationsById,
    );
    final conversation = conversationsById[conversationId];
    if (conversation != null) {
      if (!conversation.messages.any((entry) => entry.id == message.id)) {
        final messages = [...conversation.messages]
          ..removeWhere(
            (entry) =>
                entry.id.startsWith('local-') &&
                entry.text == message.text &&
                entry.sender == message.sender,
          )
          ..add(message);
        conversationsById[conversationId] = conversation.copyWith(
          messages: messages,
        );
      }
    }

    var threads = [...current.threads];
    final index = threads.indexWhere((thread) => thread.id == conversationId);
    if (index >= 0) {
      final thread = threads.removeAt(index);
      threads.insert(
        0,
        MessageThread(
          id: thread.id,
          customerUserId: thread.customerUserId,
          title: thread.title,
          preview: preview,
          timeLabel: 'now',
          kind: thread.kind,
          initials: thread.initials,
          photoUrl: thread.photoUrl,
          isUnread: markThreadUnread,
          unreadCount: markThreadUnread
              ? (thread.unreadCount <= 0 ? 1 : thread.unreadCount + 1)
              : thread.unreadCount,
          isOnline: thread.isOnline,
          tag: thread.tag,
          isArchived: thread.isArchived,
        ),
      );
    } else {
      unawaited(refresh());
      state = AsyncData(current.copyWith(conversationsById: conversationsById));
      return;
    }

    state = AsyncData(
      current.copyWith(threads: threads, conversationsById: conversationsById),
    );
  }

  Future<VendorConversation> loadConversation(
    String conversationId, {
    bool forceRefresh = false,
  }) async {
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
    if (!forceRefresh) {
      final cached = current.conversationsById[conversationId];
      if (cached != null) return cached;
    }

    final conversation = await ref
        .read(vendorMessagesRepositoryProvider)
        .loadConversation(conversationId);
    final latest = state.value ?? const VendorMessagesState();
    final conversationsById = Map<String, VendorConversation>.from(
      latest.conversationsById,
    );
    conversationsById[conversationId] = conversation;
    state = AsyncData(latest.copyWith(conversationsById: conversationsById));
    return conversation;
  }

  /// Blocks the customer in [conversationId] (App Store guideline 1.2). The
  /// backend hides the thread and files a report for moderation.
  Future<void> blockConversation(String conversationId) async {
    await ref
        .read(vendorMessagesRepositoryProvider)
        .blockConversation(conversationId);
    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          threads: current.threads
              .where((thread) => thread.id != conversationId)
              .toList(),
        ),
      );
    }
  }

  Future<void> markRead(String conversationId) async {
    final current = state.value;
    if (current != null) {
      final threads = current.threads.map((thread) {
        if (thread.id != conversationId) return thread;
        return MessageThread(
          id: thread.id,
          customerUserId: thread.customerUserId,
          title: thread.title,
          preview: thread.preview,
          timeLabel: thread.timeLabel,
          kind: thread.kind,
          initials: thread.initials,
          photoUrl: thread.photoUrl,
          isUnread: false,
          unreadCount: 0,
          isOnline: thread.isOnline,
          tag: thread.tag,
          isArchived: thread.isArchived,
        );
      }).toList();
      state = AsyncData(current.copyWith(threads: threads));
    }

    if (!AppConfig.useApi) return;
    try {
      await ref.read(vendorMessagesRepositoryProvider).markRead(conversationId);
    } catch (_) {
      // Keep the optimistic read state; the next inbox refresh corrects it.
    }
  }

  Future<VendorChatMessage> sendMessage(
    String conversationId,
    String body, {
    String? mediaAssetId,
    String? localMediaPath,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty && mediaAssetId == null && localMediaPath == null) {
      throw ArgumentError('Message body is required');
    }

    final now = DateTime.now();
    final hour = now.hour > 12
        ? now.hour - 12
        : (now.hour == 0 ? 12 : now.hour);
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.hour >= 12 ? 'PM' : 'AM';
    final optimistic = VendorChatMessage(
      id: 'local-${now.microsecondsSinceEpoch}',
      sender: VendorChatSender.vendor,
      text: trimmed,
      timeLabel: '$hour:$minute $period',
      isRead: false,
      mediaUrl: localMediaPath,
    );

    final current = state.value ?? const VendorMessagesState();
    final conversation = current.conversationsById[conversationId];
    if (conversation != null) {
      final conversationsById = Map<String, VendorConversation>.from(
        current.conversationsById,
      );
      conversationsById[conversationId] = conversation.copyWith(
        messages: [...conversation.messages, optimistic],
      );
      state = AsyncData(current.copyWith(conversationsById: conversationsById));
    }

    if (!AppConfig.useApi) {
      return optimistic;
    }

    try {
      final message = await ref
          .read(vendorMessagesRepositoryProvider)
          .sendMessage(conversationId, trimmed, mediaAssetId: mediaAssetId);

      final latest = state.value ?? const VendorMessagesState();
      final latestConversation = latest.conversationsById[conversationId];
      if (latestConversation != null) {
        final conversationsById = Map<String, VendorConversation>.from(
          latest.conversationsById,
        );
        final messages = [...latestConversation.messages];
        final optimisticIndex = messages.indexWhere(
          (entry) => entry.id == optimistic.id,
        );
        if (optimisticIndex >= 0) {
          messages[optimisticIndex] = message;
        } else if (!messages.any((entry) => entry.id == message.id)) {
          messages.add(message);
        }
        conversationsById[conversationId] = latestConversation.copyWith(
          messages: messages,
        );
        state = AsyncData(
          latest.copyWith(conversationsById: conversationsById),
        );
      }
      await refresh();
      return message;
    } catch (error) {
      final latest = state.value ?? const VendorMessagesState();
      final latestConversation = latest.conversationsById[conversationId];
      if (latestConversation != null) {
        final conversationsById = Map<String, VendorConversation>.from(
          latest.conversationsById,
        );
        conversationsById[conversationId] = latestConversation.copyWith(
          messages: latestConversation.messages
              .where((entry) => entry.id != optimistic.id)
              .toList(),
        );
        state = AsyncData(
          latest.copyWith(conversationsById: conversationsById),
        );
      }
      rethrow;
    }
  }
}
