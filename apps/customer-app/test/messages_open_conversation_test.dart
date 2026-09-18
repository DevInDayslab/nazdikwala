import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/features/messages/application/messages_provider.dart';
import 'package:customer_app/features/messages/application/messages_repository_provider.dart';
import 'package:customer_app/features/messages/repository/messages_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeMessagesRepository implements MessagesRepository {
  int listCalls = 0;
  int getOrCreateCalls = 0;
  List<ApiConversationSummary> summaries = const [];

  @override
  Future<List<ApiConversationSummary>> listConversations() async {
    listCalls += 1;
    return summaries;
  }

  @override
  Future<ApiConversationDetail> getOrCreateConversation({
    String? vendorId,
    String? orderId,
  }) async {
    getOrCreateCalls += 1;
    return ApiConversationDetail(
      id: 'c1',
      vendorId: vendorId ?? 'v1',
      vendorName: 'Shop',
      kind: orderId == null ? 'SELLER' : 'ORDER',
      orderId: orderId,
    );
  }

  @override
  Future<ApiConversationDetail> getConversation(String conversationId) {
    throw UnimplementedError();
  }

  @override
  Future<List<ApiChatMessage>> listMessages(String conversationId) async {
    return const [];
  }

  @override
  Future<ApiChatMessage> sendMessage(String conversationId, String body) {
    throw UnimplementedError();
  }

  @override
  Future<void> markRead(String conversationId) async {}
}

void main() {
  setUp(() {
    AppConfig.useApiOverride = true;
  });

  tearDown(() {
    AppConfig.useApiOverride = null;
  });

  ProviderContainer containerWith(_FakeMessagesRepository repo) {
    final container = ProviderContainer(
      overrides: [messagesRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('openShopConversation does not refetch the inbox', () async {
    final repo = _FakeMessagesRepository();
    final container = containerWith(repo);

    await container.read(messagesProvider.future);
    expect(repo.listCalls, 1);

    final id = await container
        .read(messagesProvider.notifier)
        .openShopConversation('v1');

    expect(id, 'c1');
    expect(repo.getOrCreateCalls, 1);
    expect(repo.listCalls, 1);
    expect(
      container.read(messagesProvider).value?.conversationById('c1'),
      isNotNull,
    );
  });

  test('openShopConversation reuses an existing shop thread', () async {
    final repo = _FakeMessagesRepository()
      ..summaries = const [
        ApiConversationSummary(
          id: 'existing',
          vendorId: 'v1',
          vendorName: 'Shop',
          lastMessagePreview: 'hi',
          timeLabel: 'now',
          unreadCount: 0,
          isRead: true,
          kind: 'SELLER',
        ),
      ];
    final container = containerWith(repo);

    await container.read(messagesProvider.future);
    final id = await container
        .read(messagesProvider.notifier)
        .openShopConversation('v1');

    expect(id, 'existing');
    expect(repo.getOrCreateCalls, 0);
    expect(repo.listCalls, 1);
  });
}
