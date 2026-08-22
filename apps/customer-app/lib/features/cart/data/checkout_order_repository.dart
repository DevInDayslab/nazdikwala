import '../../../core/network/api_client.dart';
import '../data/checkout_order_models.dart';

class CheckoutOrderRepository {
  CheckoutOrderRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<CheckoutOrderDetail> createOrder({
    required String vendorId,
    required String fulfillmentType,
    required String paymentMode,
    String? customerAddressId,
    bool fastDelivery = false,
    String? customerNotes,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/orders',
      headers: {
        'Idempotency-Key':
            'order-${vendorId}-${DateTime.now().millisecondsSinceEpoch}',
      },
      body: {
        'vendorId': vendorId,
        'fulfillmentType': fulfillmentType,
        'paymentMode': paymentMode,
        if (customerAddressId != null) 'customerAddressId': customerAddressId,
        'fastDelivery': fastDelivery,
        if (customerNotes != null) 'customerNotes': customerNotes,
      },
    );

    final orderJson = body['order'] as Map<String, dynamic>? ?? body;
    final actions = (body['actions'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        (orderJson['actions'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];

    final detail = CheckoutOrderDetail.fromJson(orderJson);
    return detail.copyWith(actions: actions);
  }

  Future<CheckoutOrderDetail> getOrder(String orderId) async {
    final body = await _apiClient.getJson('/v1/orders/$orderId');
    return CheckoutOrderDetail.fromJson(body);
  }

  Future<DirectUpiInstructions> getDirectUpiInstructions(String orderId) async {
    final body = await _apiClient.postJson(
      '/v1/payments/direct-upi/instructions',
      body: {'orderId': orderId},
    );
    return DirectUpiInstructions.fromJson(body);
  }

  Future<Map<String, dynamic>> confirmCustomerPayment({
    required String orderId,
    String? screenshotAssetId,
  }) {
    return _apiClient.postJson(
      '/v1/orders/$orderId/payment-confirmations',
      body: {
        'role': 'customer',
        if (screenshotAssetId != null) 'screenshotAssetId': screenshotAssetId,
      },
    );
  }

  Future<String> uploadPaymentScreenshot({
    required List<int> bytes,
    required String contentType,
  }) async {
    final intent = await _apiClient.postJson(
      '/v1/media/upload-intents',
      body: {
        'purpose': 'payment_screenshot',
        'contentType': contentType,
        'byteSize': bytes.length,
      },
    );
    final assetId = intent['assetId'] as String;
    final uploadUrl = intent['uploadUrl'] as String;
    await _apiClient.putBytes(
      uploadUrl,
      bytes: bytes,
      contentType: contentType,
    );
    return assetId;
  }
}
