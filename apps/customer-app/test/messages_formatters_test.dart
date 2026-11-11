import 'package:flutter_test/flutter_test.dart';
import 'package:customer_app/features/messages/data/messages_formatters.dart';

void main() {
  test('bubbleTimeLabel converts UTC API instants to local clock time', () {
    final utc = DateTime.parse('2024-06-15T12:00:00.000Z');
    expect(MessagesFormatters.bubbleTimeLabel(utc), '5:30 PM');
  });

  test('parseApiTimestamp returns local DateTime for Z-suffixed strings', () {
    final local = MessagesFormatters.parseApiTimestamp('2024-06-15T12:00:00.000Z');
    expect(local, isNotNull);
    expect(local!.isUtc, isFalse);
    expect(local.hour, 17);
    expect(local.minute, 30);
  });
}
