import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/features/messages/application/messages_provider.dart';
import 'package:customer_app/features/messages/application/messages_repository_provider.dart';
import 'package:customer_app/features/messages/repository/messages_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeMessagesRepository implements MessagesRepository {
  List<ApiConversationSummary> summaries;

  _FakeMessagesRepository(this.summaries);

  @override
  Future<List<ApiConversationSummary>> listConversations() async => summaries;

  @override
  Future<void> markRead(String conversationId) async {}

  @override
  Future<void> blockConversation(String conversationId) async {}

  @override
  Future<ApiConversationDetail> getOrCreateConversation({
    String? vendorId,
    String? orderId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<ApiConversationDetail> getConversation(String conversationId) {
    throw UnimplementedError();
  }

  @override
  Future<List<ApiChatMessage>> listMessages(String conversationId) async =>
      const [];

  @override
  Future<ApiChatMessage> sendMessage(String conversationId, String body) {
    throw UnimplementedError();
  }
}

void main() {
  setUp(() {
    AppConfig.useApiOverride = true;
  });

  tearDown(() {
    AppConfig.useApiOverride = null;
  });

  test(
    'markConversationReadLocally clears unread before inbox refresh catches up',
    () async {
      final repo = _FakeMessagesRepository(const [
        ApiConversationSummary(
          id: 'c1',
          vendorId: 'v1',
          vendorName: 'Store',
          lastMessagePreview: 'Hello',
          timeLabel: 'now',
          unreadCount: 3,
          isRead: false,
          kind: 'SELLER',
        ),
      ]);
      final container = ProviderContainer(
        overrides: [messagesRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(messagesProvider.future);
      final notifier = container.read(messagesProvider.notifier);
      notifier.markConversationReadLocally('c1');

      final afterLocal = container
          .read(messagesProvider)
          .value!
          .conversationById('c1')!;
      expect(afterLocal.hasUnread, isFalse);

      repo.summaries = const [
        ApiConversationSummary(
          id: 'c1',
          vendorId: 'v1',
          vendorName: 'Store',
          lastMessagePreview: 'Hello',
          timeLabel: 'now',
          unreadCount: 3,
          isRead: false,
          kind: 'SELLER',
        ),
      ];
      await notifier.refresh();

      final afterRefresh = container
          .read(messagesProvider)
          .value!
          .conversationById('c1')!;
      expect(afterRefresh.hasUnread, isFalse);
    },
  );
}
