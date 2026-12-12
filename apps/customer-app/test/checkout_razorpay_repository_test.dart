import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:customer_app/features/cart/data/checkout_order_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('createRazorpayOrder posts the Gloxal order id', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final client = _RecordingApiClient(TokenStorage(prefs));
    final repo = CheckoutOrderRepository(client);

    final session = await repo.createRazorpayOrder(
      '11111111-1111-1111-1111-111111111111',
    );

    expect(client.path, '/v1/payments/razorpay/orders');
    expect(client.body, {'orderId': '11111111-1111-1111-1111-111111111111'});
    expect(session.razorpayOrderId, 'rzp_order_test');
    expect(session.amountMinor, 68000);
  });

  test('verifyRazorpayPayment posts SDK payment fields', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final client = _RecordingApiClient(TokenStorage(prefs));
    final repo = CheckoutOrderRepository(client);

    await repo.verifyRazorpayPayment(
      orderId: '11111111-1111-1111-1111-111111111111',
      razorpayOrderId: 'rzp_order_test',
      razorpayPaymentId: 'pay_test',
      razorpaySignature: 'sig',
    );

    expect(client.path, '/v1/payments/razorpay/verify');
    expect(client.body, {
      'orderId': '11111111-1111-1111-1111-111111111111',
      'razorpayOrderId': 'rzp_order_test',
      'razorpayPaymentId': 'pay_test',
      'razorpaySignature': 'sig',
    });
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
    if (path.endsWith('/verify')) {
      return {
        'orderId': body?['orderId'],
        'paymentStatus': 'CAPTURED',
        'verified': true,
      };
    }
    return {
      'orderId': body?['orderId'],
      'razorpayOrderId': 'rzp_order_test',
      'amountMinor': 68000,
      'currency': 'INR',
      'keyId': 'rzp_test_placeholder',
    };
  }
}
