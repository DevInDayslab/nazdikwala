import '../../../core/network/api_client.dart';
import '../data/cart_models.dart';
import '../data/checkout_order_models.dart';
import '../data/direct_upi.dart';

class CheckoutOrderRepository {
  CheckoutOrderRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<CheckoutOrderDetail> createOrder({
    required String vendorId,
    required List<CartLineItem> cartItems,
    required String fulfillmentType,
    required String paymentMode,
    String? customerAddressId,
    bool fastDelivery = false,
    String? customerNotes,
    String? couponCode,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/orders',
      headers: {
        'Idempotency-Key': _idempotencyKey(vendorId, cartItems),
      },
      body: {
        'vendorId': vendorId,
        'fulfillmentType': fulfillmentType,
        'paymentMode': paymentMode,
        if (customerAddressId != null) 'customerAddressId': customerAddressId,
        'fastDelivery': fastDelivery,
        if (customerNotes != null) 'customerNotes': customerNotes,
        if (couponCode != null) 'couponCode': couponCode,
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

  Future<RazorpayOrderSession> createRazorpayOrder(String orderId) async {
    final body = await _apiClient.postJson(
      '/v1/payments/razorpay/orders',
      body: {'orderId': orderId},
    );
    return RazorpayOrderSession.fromJson(body);
  }

  Future<void> verifyRazorpayPayment({
    required String orderId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    await _apiClient.postJson(
      '/v1/payments/razorpay/verify',
      headers: {'Idempotency-Key': 'verify-$razorpayOrderId'},
      body: {
        'orderId': orderId,
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
  }
}

String _idempotencyKey(String vendorId, List<CartLineItem> items) {
  return 'order-$vendorId-${_cartContentsHash(items)}';
}

String _cartContentsHash(List<CartLineItem> items) {
  final sorted = [...items]
    ..sort((a, b) {
      final byProduct = a.productId.compareTo(b.productId);
      if (byProduct != 0) {
        return byProduct;
      }
      return a.quantity.compareTo(b.quantity);
    });
  final canonical = sorted
      .map((item) => '${item.productId}:${item.quantity}')
      .join('|');
  return _fnv1aHex(canonical);
}

String _fnv1aHex(String input) {
  const fnvPrime = 0x01000193;
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * fnvPrime) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}
