import 'package:flutter_test/flutter_test.dart';
import 'package:customer_app/features/messages/data/messages_formatters.dart';
import 'package:customer_app/features/messages/data/messages_models.dart';

void main() {
  test('bubbleTimeLabel converts UTC API instants to local clock time', () {
    final utc = DateTime.parse('2024-06-15T12:00:00.000Z');
    expect(MessagesFormatters.bubbleTimeLabel(utc), '5:30 PM');
  });

  test('parseApiTimestamp returns local DateTime for Z-suffixed strings', () {
    final local = MessagesFormatters.parseApiTimestamp(
      '2024-06-15T12:00:00.000Z',
    );
    expect(local, isNotNull);
    expect(local!.isUtc, isFalse);
    expect(local.hour, 17);
    expect(local.minute, 30);
  });

  test('outgoingReceipt follows WhatsApp sending → delivered → seen', () {
    final now = DateTime(2024, 6, 15, 12);
    final sending = ChatMessage(
      id: 'local-1',
      sender: MessageSender.customer,
      text: 'Hi',
      timestamp: now,
    );
    final delivered = ChatMessage(
      id: 'msg-1',
      sender: MessageSender.customer,
      text: 'Hi',
      timestamp: now,
      isRead: false,
    );
    final seen = delivered.copyWith(isRead: true);

    expect(
      MessagesFormatters.outgoingReceipt(sending),
      OutgoingMessageReceipt.sending,
    );
    expect(
      MessagesFormatters.outgoingReceipt(delivered),
      OutgoingMessageReceipt.delivered,
    );
    expect(
      MessagesFormatters.outgoingReceipt(seen),
      OutgoingMessageReceipt.seen,
    );
  });
}
