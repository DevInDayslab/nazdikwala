import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:customer_app/features/events/data/events_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('purchaseTickets posts quantity to /v1/events/:id/tickets', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final client = _RecordingApiClient(TokenStorage(prefs));
    final repo = EventsRepository(client);

    final session = await repo.purchaseTickets('evt-1', quantity: 2);

    expect(client.path, '/v1/events/evt-1/tickets');
    expect(client.body?['quantity'], 2);
    expect(session.captured, isTrue);
    expect(session.ticket.ticketCode, 'NWABC');
    expect(session.tickets, hasLength(2));
    expect(session.tickets.map((t) => t.ticketCode).toSet(), hasLength(2));
  });
}

class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(super.tokenStorage);

  String? path;
  Map<String, dynamic>? body;

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    this.path = path;
    this.body = body;
    return {
      'captured': true,
      'amountMinor': 20000,
      'keyId': 'rzp_test',
      'tickets': [
        {
          'id': 't1',
          'eventId': 'evt-1',
          'ticketCode': 'NWABC',
          'qrPayload': 'nw1.t1.NWABC.sig',
          'status': 'CONFIRMED',
          'quantity': 1,
          'amountMinor': 10000,
        },
        {
          'id': 't2',
          'eventId': 'evt-1',
          'ticketCode': 'NWDEF',
          'qrPayload': 'nw1.t2.NWDEF.sig',
          'status': 'CONFIRMED',
          'quantity': 1,
          'amountMinor': 10000,
        },
      ],
    };
  }
}
