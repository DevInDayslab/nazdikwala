import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:customer_app/features/orders/data/orders_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('cancelOrder posts to /v1/orders/:id/cancel', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final client = _RecordingApiClient(TokenStorage(prefs));
    final repo = OrdersRepositoryImpl(client);

    final detail = await repo.cancelOrder(
      orderId: 'order-123',
      reason: 'Changed my mind',
    );

    expect(client.path, '/v1/orders/order-123/cancel');
    expect(client.body, {'reason': 'Changed my mind'});
    expect(detail.id, 'order-123');
    expect(detail.rawOrderStatus, 'CANCELLED');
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
      'id': 'order-123',
      'orderNumber': 'NZ1',
      'orderStatus': 'CANCELLED',
      'paymentStatus': 'PENDING',
      'paymentMode': 'COD',
      'fulfillmentType': 'VENDOR_DELIVERY',
      'vendorId': 'vendor-1',
      'shopName': 'Test Shop',
      'actions': <String>[],
    };
  }
}
