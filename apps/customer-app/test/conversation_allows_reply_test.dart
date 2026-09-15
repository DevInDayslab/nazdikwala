import 'package:customer_app/features/messages/data/messages_mock_data.dart';
import 'package:customer_app/features/messages/data/messages_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mock order-update thread stays read-only', () {
    final conversation = MessagesMockData.conversations.firstWhere(
      (entry) => entry.kind == ConversationKind.orderUpdate,
    );

    expect(conversation.shopId, isNull);
    expect(conversation.allowsReply, isFalse);
  });

  test('live order chat with a shopId allows replies', () {
    const conversation = Conversation(
      id: 'live-order-chat',
      title: 'Test',
      lastMessagePreview: 'hello',
      timeLabel: 'now',
      kind: ConversationKind.orderUpdate,
      shopId: 'vendor-1',
      orderId: 'order-1',
    );

    expect(conversation.allowsReply, isTrue);
  });
}
