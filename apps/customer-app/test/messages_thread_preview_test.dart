import 'package:customer_app/features/messages/data/messages_formatters.dart';
import 'package:customer_app/features/messages/data/messages_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('inbox preview follows newest loaded thread message', () {
    final older = DateTime(2026, 11, 12, 18, 0);
    final newer = DateTime(2026, 11, 13, 0, 27);
    const conversation = Conversation(
      id: 'c1',
      title: 'Saksham Store',
      lastMessagePreview: 'Audible?',
      timeLabel: '1d',
      kind: ConversationKind.seller,
      lastMessageAt: null,
    );
    final state = MessagesState(
      conversations: const [conversation],
      threads: {
        'c1': [
          ChatMessage(
            id: 'm1',
            sender: MessageSender.customer,
            text: 'Audible?',
            timestamp: older,
          ),
          ChatMessage(
            id: 'm2',
            sender: MessageSender.seller,
            text: 'Do you have two stores?',
            timestamp: newer,
          ),
        ],
      },
    );

    final display = state.displayConversations.single;
    expect(display.lastMessagePreview, 'Do you have two stores?');
    expect(
      display.timeLabel,
      MessagesFormatters.relativeListTime(newer),
    );
  });
}
