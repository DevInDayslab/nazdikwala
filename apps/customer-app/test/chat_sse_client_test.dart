import 'package:customer_app/core/network/api_availability.dart';
import 'package:customer_app/core/network/chat_sse_client.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('does not schedule reconnect while unreachable', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final availability = ApiAvailability()..markUnreachable();
    final client = ChatSseClient(
      TokenStorage(prefs),
      availability: availability,
    );

    await client.connect(path: '/v1/conversations/events', onEvent: (_) {});
    await Future<void>.delayed(Duration.zero);

    expect(client.hasPendingReconnect, isFalse);
    await client.dispose();
  });
}
