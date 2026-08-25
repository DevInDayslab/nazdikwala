import '../../../core/network/api_client.dart';
import '../data/checkout_order_models.dart';
import '../data/direct_upi.dart';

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
            'order-$vendorId-${DateTime.now().millisecondsSinceEpoch}',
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

    return CheckoutOrderDetail.fromApi(body);
  }

  Future<CheckoutOrderDetail> getOrder(String orderId) async {
    final body = await _apiClient.getJson('/v1/orders/$orderId');
    return CheckoutOrderDetail.fromApi(body);
  }

  Future<DirectUpiInstructions> getDirectUpiInstructions(String orderId) async {
    final body = await _apiClient.postJson(
      '/v1/payments/direct-upi/instructions',
      body: {'orderId': orderId},
    );
    final instructions = DirectUpiInstructions.fromJson(body);
    if (instructions.deepLink.isNotEmpty) {
      return instructions;
    }

    final amount = instructions.amount ??
        amountMajorFromMinor(instructions.amountMinor);
    final uri = buildUpiPayUri(
      vendorUpiId: instructions.upiId,
      vendorName: instructions.vendorName ?? 'Vendor',
      amountMajor: amount,
      orderNumber: instructions.orderNumber ?? orderId,
    );
    return DirectUpiInstructions(
      orderId: instructions.orderId,
      upiId: instructions.upiId,
      deepLink: uri.toString(),
      amountMinor: instructions.amountMinor,
      orderNumber: instructions.orderNumber,
      vendorName: instructions.vendorName,
      upiQrUrl: instructions.upiQrUrl,
      amount: amount,
    );
  }

  Future<Map<String, dynamic>> confirmCustomerPayment({
    required String orderId,
    String? screenshotAssetId,
  }) {
    return _apiClient.postJson(
      '/v1/orders/$orderId/payment-confirmations',
      body: {
        'role': 'customer',
        'screenshotAssetId': screenshotAssetId,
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
