import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:customer_app/features/notifications/data/notifications_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('listInbox calls GET /v1/notifications', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final client = _RecordingApiClient(TokenStorage(prefs));
    final repo = NotificationsRepository(client);

    final items = await repo.listInbox();

    expect(client.path, '/v1/notifications');
    expect(items, hasLength(1));
    expect(items.first.title, 'Order packed');
  });
}

class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(super.tokenStorage);

  String? path;

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    this.path = path;
    return {
      'data': [
        {
          'id': 'n1',
          'type': 'ORDER_UPDATE',
          'title': 'Order packed',
          'body': 'Your order is ready',
        },
      ],
    };
  }
}
