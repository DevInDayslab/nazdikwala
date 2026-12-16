import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/chat_sse_client.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../data/messages_formatters.dart';
import '../data/messages_mock_data.dart';
import '../data/messages_models.dart';
import '../repository/messages_repository.dart';
import 'messages_repository_provider.dart';

final messagesProvider = AsyncNotifierProvider<MessagesNotifier, MessagesState>(
  MessagesNotifier.new,
);

final messagesUnreadBadgeProvider = Provider<int>((ref) {
  return ref.watch(messagesProvider).value?.unreadCount ?? 0;
});

class MessagesNotifier extends AsyncNotifier<MessagesState> {
  static const _inboxPollInterval = Duration(seconds: 12);

  ChatSseClient? _chatSse;
  ChatSseClient? _inboxSse;
  String? _watchingConversationId;
  var _inboxWatchActive = false;
  var _globalInboxSync = false;
  var _foregroundSync = false;
  Timer? _inboxPollTimer;
  final _locallyReadConversationIds = <String>{};

  @override
  Future<MessagesState> build() async {
    ref.keepAlive();
    ref.onDispose(() {
      _inboxPollTimer?.cancel();
      _inboxPollTimer = null;
      unawaited(_chatSse?.dispose());
      unawaited(_inboxSse?.dispose());
      _chatSse = null;
      _inboxSse = null;
    });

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
    final conversations = _applyLocalReadOverrides(
      summaries.map(_mapConversation).toList(),
    );
    for (final conversation in conversations) {
      if (conversation.isRead && conversation.unreadCount == 0) {
        _locallyReadConversationIds.remove(conversation.id);
      }
    }
    return MessagesState(conversations: conversations, threads: const {});
  }

  Future<void> refresh() async {
    if (!AppConfig.useApi) return;
    final result = await AsyncValue.guard(_loadFromApi);
    final loaded = result.value;
    if (loaded == null) {
      state = result;
      return;
    }
    final conversations = _applyLocalReadOverrides(loaded.conversations);
    for (final conversation in conversations) {
      if (conversation.isRead && conversation.unreadCount == 0) {
        _locallyReadConversationIds.remove(conversation.id);
      }
    }
    // Read now, not before the request: a chat may have loaded meanwhile.
    final current = state.value?.threads;
    final threads = current != null && current.isNotEmpty
        ? current
        : loaded.threads;
    state = AsyncData(
      loaded.copyWith(conversations: conversations, threads: threads),
    );
  }

  Future<void> ensureGlobalInboxSync() async {
    if (!AppConfig.useApi || _globalInboxSync) return;
    if (!ref.read(onboardingProvider).isAuthenticated) return;
    _globalInboxSync = true;
    await startInboxWatch();
    _syncInboxPolling();
  }

  Future<void> stopGlobalInboxSync() async {
    if (!_globalInboxSync) return;
    _globalInboxSync = false;
    _inboxPollTimer?.cancel();
    _inboxPollTimer = null;
    await stopInboxWatch();
  }

  void setForegroundSync(bool enabled) {
    _foregroundSync = enabled;
    if (enabled && _globalInboxSync && AppConfig.useApi) {
      unawaited(refresh());
    }
    _syncInboxPolling();
  }

  void _syncInboxPolling() {
    if (!_globalInboxSync || !_foregroundSync || !AppConfig.useApi) {
      _inboxPollTimer?.cancel();
      _inboxPollTimer = null;
      return;
    }
    if (_inboxPollTimer != null) return;
    _inboxPollTimer = Timer.periodic(_inboxPollInterval, (_) {
      if (ref.read(apiAvailabilityProvider).isUnreachable) return;
      unawaited(refresh());
      final watching = _watchingConversationId;
      if (watching != null) {
        unawaited(ensureConversationLoaded(watching, forceRefresh: true));
      }
    });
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

  Future<void> ensureConversationLoaded(
    String conversationId, {
    bool forceRefresh = false,
  }) async {
    if (!AppConfig.useApi) return;
    final current = state.value;
    if (current == null) return;
    if (!forceRefresh && current.threads.containsKey(conversationId)) return;

    final repository = ref.read(messagesRepositoryProvider);
    final messages = await repository.listMessages(conversationId);
    final latest = state.value;
    if (latest == null) return;
    final threads = Map<String, List<ChatMessage>>.from(latest.threads);
    threads[conversationId] = messages.map(_mapMessage).toList();
    final conversations = [...latest.conversations];
    _applyThreadToConversation(conversations, conversationId, threads);
    state = AsyncData(
      latest.copyWith(threads: threads, conversations: conversations),
    );
  }

  Future<void> startLiveChat(String conversationId) async {
    if (!AppConfig.useApi) return;
    await stopLiveChat();
    _watchingConversationId = conversationId;

    final hasThread = state.value?.threads.containsKey(conversationId) ?? false;
    if (hasThread) {
      unawaited(ensureConversationLoaded(conversationId, forceRefresh: true));
    } else {
      unawaited(ensureConversationLoaded(conversationId));
    }

    final client = ChatSseClient(
      ref.read(tokenStorageProvider),
      availability: ref.read(apiAvailabilityProvider),
    );
    _chatSse = client;
    unawaited(
      client.connect(
        path: '/v1/conversations/$conversationId/events',
        onEvent: (event) {
          if (_watchingConversationId != conversationId) return;
          _handleRealtimeEvent(event);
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

  Future<void> startInboxWatch() async {
    if (!AppConfig.useApi || _inboxWatchActive) return;
    _inboxWatchActive = true;

    final client = ChatSseClient(
      ref.read(tokenStorageProvider),
      availability: ref.read(apiAvailabilityProvider),
    );
    _inboxSse = client;
    await client.connect(
      path: '/v1/conversations/events',
      onEvent: (event) {
        if (!_inboxWatchActive) return;
        _handleRealtimeEvent(event);
      },
    );
  }

  Future<void> stopInboxWatch() async {
    _inboxWatchActive = false;
    final client = _inboxSse;
    _inboxSse = null;
    await client?.dispose();
  }

  void _handleRealtimeEvent(Map<String, dynamic> event) {
    final type = event['type'] as String?;
    switch (type) {
      case 'message.created':
        _handleMessageCreated(event);
      case 'presence.changed':
        _handlePresenceChanged(event);
      case 'conversation.read':
        _handleConversationRead(event);
      default:
        break;
    }
  }

  void _handleMessageCreated(Map<String, dynamic> event) {
    final conversationId = event['conversationId'] as String?;
    final messageJson = event['message'];
    if (conversationId == null || messageJson is! Map<String, dynamic>) {
      return;
    }

    final message = _mapMessage(
      ApiChatMessage(
        id: messageJson['id'] as String? ?? '',
        senderRole: messageJson['senderRole'] as String? ?? 'CUSTOMER',
        body: messageJson['body'] as String? ?? '',
        createdAt: messageJson['createdAt'] as String? ?? '',
        timeLabel: messageJson['timeLabel'] as String? ?? '',
        isRead: messageJson['isRead'] as bool? ?? false,
        mediaUrl: messageJson['mediaUrl'] as String?,
      ),
    );
    if (message.id.isEmpty) return;

    final preview = event['preview'] as String? ?? message.text;
    final lastMessageAt =
        MessagesFormatters.parseApiTimestamp(
          event['lastMessageAt'] as String?,
        ) ??
        message.timestamp;
    final viewingThisChat = _watchingConversationId == conversationId;
    ingestRemoteMessage(
      conversationId: conversationId,
      message: message,
      preview: preview,
      lastMessageAt: lastMessageAt,
      markIncomingUnread: !viewingThisChat,
    );
    if (!viewingThisChat && message.sender == MessageSender.seller) {
      unawaited(
        _showIncomingMessageNotification(
          conversationId: conversationId,
          preview: preview,
        ),
      );
    }
  }

  void _handlePresenceChanged(Map<String, dynamic> event) {
    if (event['subjectType'] != 'VENDOR') return;
    final vendorId = event['subjectId'] as String?;
    final isOnline = event['isOnline'] as bool? ?? false;
    if (vendorId == null) return;

    final current = state.value;
    if (current == null) return;

    final conversations = current.conversations.map((conversation) {
      if (conversation.shopId != vendorId) return conversation;
      return conversation.copyWith(isOnline: isOnline);
    }).toList();

    state = AsyncData(current.copyWith(conversations: conversations));
  }

  void _handleConversationRead(Map<String, dynamic> event) {
    final conversationId = event['conversationId'] as String?;
    if (conversationId == null) return;

    final current = state.value;
    if (current == null) return;

    if (event['readerRole'] == 'VENDOR') {
      final threads = Map<String, List<ChatMessage>>.from(current.threads);
      final messages = threads[conversationId];
      if (messages != null) {
        threads[conversationId] = messages
            .map(
              (message) => message.sender == MessageSender.customer
                  ? message.copyWith(isRead: true)
                  : message,
            )
            .toList();
      }
      state = AsyncData(current.copyWith(threads: threads));
    }
  }

  void ingestRemoteMessage({
    required String conversationId,
    required ChatMessage message,
    required String preview,
    required DateTime lastMessageAt,
    required bool markIncomingUnread,
  }) {
    final current = state.value;
    if (current == null) return;

    final threads = Map<String, List<ChatMessage>>.from(current.threads);
    final existing = List<ChatMessage>.from(
      threads[conversationId] ?? const [],
    );
    if (existing.any((entry) => entry.id == message.id)) {
      return;
    }
    existing.removeWhere(
      (entry) =>
          entry.id.startsWith('local-') &&
          entry.text == message.text &&
          entry.sender == message.sender,
    );
    existing.add(message);
    threads[conversationId] = existing;

    final isOwn = message.sender == MessageSender.customer;
    var conversations = [...current.conversations];
    final index = conversations.indexWhere((c) => c.id == conversationId);
    if (index >= 0) {
      final entry = conversations.removeAt(index);
      final shouldMarkUnread = !isOwn && markIncomingUnread;
      if (shouldMarkUnread) {
        _locallyReadConversationIds.remove(conversationId);
      }
      conversations.insert(
        0,
        entry.copyWith(
          lastMessagePreview: preview,
          timeLabel: 'now',
          lastMessageAt: lastMessageAt,
          isRead: !shouldMarkUnread,
          unreadCount: shouldMarkUnread
              ? entry.unreadCount + 1
              : entry.unreadCount,
        ),
      );
    }

    state = AsyncData(
      current.copyWith(conversations: conversations, threads: threads),
    );
  }

  void markConversationReadLocally(String conversationId) {
    _locallyReadConversationIds.add(conversationId);

    final current = state.value;
    if (current == null) return;

    final conversations = current.conversations
        .map(
          (conversation) => conversation.id == conversationId
              ? conversation.copyWith(isRead: true, unreadCount: 0)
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
      current.copyWith(conversations: conversations, threads: threads),
    );
  }

  /// Blocks the shop behind [conversationId]; the thread disappears from the
  /// inbox once the refreshed list no longer contains it.
  Future<void> blockConversation(String conversationId) async {
    await ref
        .read(messagesRepositoryProvider)
        .blockConversation(conversationId);
    await refresh();
  }

  Future<void> markConversationRead(String conversationId) async {
    markConversationReadLocally(conversationId);

    if (!AppConfig.useApi) return;
    try {
      await ref.read(messagesRepositoryProvider).markRead(conversationId);
    } catch (_) {
      // Keep the optimistic read state; the next inbox refresh corrects it.
    }
  }

  List<Conversation> _applyLocalReadOverrides(
    List<Conversation> conversations,
  ) {
    if (_locallyReadConversationIds.isEmpty) return conversations;
    return conversations
        .map(
          (conversation) =>
              _locallyReadConversationIds.contains(conversation.id) &&
                  conversation.hasUnread
              ? conversation.copyWith(isRead: true, unreadCount: 0)
              : conversation,
        )
        .toList();
  }

  Future<void> sendMessage(String conversationId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final current = state.value;
    if (current == null) return;

    final conversation = current.conversationById(conversationId);
    if (conversation == null || !conversation.allowsReply) return;

    final optimistic = ChatMessage(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      sender: MessageSender.customer,
      text: trimmed,
      timestamp: DateTime.now(),
      isRead: false,
    );

    final threads = Map<String, List<ChatMessage>>.from(current.threads);
    final existing = List<ChatMessage>.from(
      threads[conversationId] ?? const [],
    );
    existing.add(optimistic);
    threads[conversationId] = existing;

    final conversations = current.conversations
        .map(
          (entry) => entry.id == conversationId
              ? entry.copyWith(
                  lastMessagePreview: trimmed,
                  timeLabel: 'now',
                  isRead: true,
                  unreadCount: 0,
                  lastMessageAt: DateTime.now(),
                )
              : entry,
        )
        .toList();

    state = AsyncData(
      current.copyWith(conversations: conversations, threads: threads),
    );

    if (!AppConfig.useApi) return;

    try {
      final sent = await ref
          .read(messagesRepositoryProvider)
          .sendMessage(conversationId, trimmed);
      final confirmed = _mapMessage(sent);
      final latest = state.value;
      if (latest == null) return;

      final nextThreads = Map<String, List<ChatMessage>>.from(latest.threads);
      final list = List<ChatMessage>.from(
        nextThreads[conversationId] ?? const [],
      );
      final optimisticIndex = list.indexWhere((m) => m.id == optimistic.id);
      if (optimisticIndex >= 0) {
        list[optimisticIndex] = confirmed;
      } else if (!list.any((m) => m.id == confirmed.id)) {
        list.add(confirmed);
      }
      nextThreads[conversationId] = list;
      state = AsyncData(latest.copyWith(threads: nextThreads));
    } catch (_) {
      final latest = state.value;
      if (latest == null) return;
      final nextThreads = Map<String, List<ChatMessage>>.from(latest.threads);
      nextThreads[conversationId] = (nextThreads[conversationId] ?? const [])
          .where((m) => m.id != optimistic.id)
          .toList();
      state = AsyncData(latest.copyWith(threads: nextThreads));
      rethrow;
    }
  }

  Future<String> openShopConversation(String vendorId) async {
    if (!AppConfig.useApi) {
      return conversationIdForShop(vendorId);
    }

    final loaded = state.value ?? await future;
    final existing = loaded.conversations
        .where((conversation) => conversation.shopId == vendorId)
        .firstOrNull;
    if (existing != null) return existing.id;

    final detail = await ref
        .read(messagesRepositoryProvider)
        .getOrCreateConversation(vendorId: vendorId);
    _ingestConversation(_mapDetail(detail));
    return detail.id;
  }

  Future<String> openOrderConversation({
    String? vendorId,
    String? orderId,
  }) async {
    if (!AppConfig.useApi) {
      return conversationIdForOrder(orderId ?? '');
    }

    final loaded = state.value ?? await future;
    if (orderId != null && orderId.isNotEmpty) {
      final existing = loaded.conversations
          .where((conversation) => conversation.orderId == orderId)
          .firstOrNull;
      if (existing != null) return existing.id;
    }

    final detail = await ref
        .read(messagesRepositoryProvider)
        .getOrCreateConversation(vendorId: vendorId, orderId: orderId);
    _ingestConversation(_mapDetail(detail));
    return detail.id;
  }

  void _ingestConversation(Conversation conversation) {
    final current =
        state.value ?? const MessagesState(conversations: [], threads: {});
    if (current.conversationById(conversation.id) != null) return;
    state = AsyncData(
      current.copyWith(conversations: [conversation, ...current.conversations]),
    );
  }

  Conversation _mapDetail(ApiConversationDetail detail) {
    return _mapConversation(
      ApiConversationSummary(
        id: detail.id,
        vendorId: detail.vendorId,
        vendorName: detail.vendorName,
        vendorImageUrl: detail.vendorImageUrl,
        orderId: detail.orderId,
        orderNumber: detail.orderNumber,
        lastMessagePreview: '',
        timeLabel: '',
        unreadCount: 0,
        isRead: true,
        kind: detail.kind,
        peerIsOnline: detail.peerIsOnline,
        shopIsOpen: detail.shopIsOpen,
        vendorPhone: detail.vendorPhone,
        peerUserId: detail.peerUserId,
        listing: detail.listing,
        canSend: detail.canSend,
        blockedByMe: detail.blockedByMe,
        peerDetails: detail.peerDetails,
      ),
    );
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
      'BUY_SELL' => ConversationKind.buySell,
      _ => ConversationKind.seller,
    };

    return Conversation(
      id: summary.id,
      title: summary.vendorName,
      lastMessagePreview: summary.lastMessagePreview,
      timeLabel: summary.timeLabel,
      kind: kind,
      imageUrl: summary.vendorImageUrl,
      shopId: kind == ConversationKind.buySell ? null : summary.vendorId,
      peerUserId: summary.peerUserId,
      listing: summary.listing,
      canSend: summary.canSend,
      blockedByMe: summary.blockedByMe,
      peerDetails: summary.peerDetails,
      isRead: summary.isRead,
      unreadCount: summary.unreadCount,
      isOnline: summary.peerIsOnline,
      shopIsOpen: summary.shopIsOpen,
      lastMessageAt: MessagesFormatters.parseApiTimestamp(
        summary.lastMessageAt,
      ),
      peerPhone: summary.vendorPhone,
      orderId: summary.orderId,
    );
  }

  void _applyThreadToConversation(
    List<Conversation> conversations,
    String conversationId,
    Map<String, List<ChatMessage>> threads,
  ) {
    final messages = threads[conversationId];
    if (messages == null || messages.isEmpty) return;
    final index = conversations.indexWhere(
      (entry) => entry.id == conversationId,
    );
    if (index < 0) return;
    final last = messages.last;
    conversations[index] = conversations[index].copyWith(
      lastMessagePreview: last.text,
      lastMessageAt: last.timestamp,
      timeLabel: MessagesFormatters.relativeListTime(last.timestamp),
    );
  }

  Future<void> _showIncomingMessageNotification({
    required String conversationId,
    required String preview,
  }) async {
    final conversation = state.value?.conversationById(conversationId);
    final title = conversation?.title.trim().isNotEmpty == true
        ? conversation!.title
        : 'New message';
    final body = preview.trim().isEmpty ? 'Sent you a message' : preview;
    await PushNotificationService.instance.showLocalBanner(
      id: conversationId.hashCode,
      title: title,
      body: body,
      payload: {'conversationId': conversationId, 'screen': 'messages'},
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
      listing: message.listing,
      timestamp:
          MessagesFormatters.parseApiTimestamp(message.createdAt) ??
          DateTime.now(),
      isRead: message.isRead,
      mediaUrl: message.mediaUrl,
    );
  }
}
