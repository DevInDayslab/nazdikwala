import '../../../core/network/api_client.dart';
import '../domain/vendor_order_api.dart';

class OrdersRepositoryImpl {
  OrdersRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  Future<List<VendorOrderApiSummary>> listOrders({
    required String status,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/vendors/me/orders',
      queryParameters: {'status': status},
    );
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map(
          (item) =>
              VendorOrderApiSummary.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<VendorOrderApiDetail> getOrder(String orderId) async {
    final body = await _apiClient.getJson('/v1/vendors/me/orders/$orderId');
    return VendorOrderApiDetail.fromJson(body);
  }

  Future<VendorOrderApiDetail> updateRider(
    String orderId, {
    required String riderName,
    required String riderPhone,
  }) async {
    final body = await _apiClient.patchJson(
      '/v1/vendors/me/orders/$orderId/rider',
      body: {
        'riderName': riderName,
        'riderPhone': riderPhone,
      },
    );
    return VendorOrderApiDetail.fromJson(body);
  }

  Future<VendorOrderApiDetail> acceptOrder(
    String vendorId,
    String orderId, {
    int? deliveryFeeMinor,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/vendors/$vendorId/orders/$orderId/accept',
      body: {
        if (deliveryFeeMinor != null) 'deliveryFeeMinor': deliveryFeeMinor,
      },
    );
    return VendorOrderApiDetail.fromJson(body);
  }

  Future<VendorOrderApiDetail> rejectOrder(
    String vendorId,
    String orderId, {
    String? reason,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/vendors/$vendorId/orders/$orderId/reject',
      body: {
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    return VendorOrderApiDetail.fromJson(body);
  }

  Future<VendorOrderApiDetail> updateOrderStatus(
    String vendorId,
    String orderId,
    String toStatus,
  ) async {
    final body = await _apiClient.postJson(
      '/v1/vendors/$vendorId/orders/$orderId/status',
      body: {'toStatus': toStatus},
    );
    return VendorOrderApiDetail.fromJson(body    );
  }

  Future<VendorOrderApiDetail> assignPlatformDelivery(String orderId) async {
    final body = await _apiClient.postJson(
      '/v1/vendors/me/orders/$orderId/delivery-assignment',
      headers: {'Idempotency-Key': 'assign-$orderId'},
    );
    return VendorOrderApiDetail.fromJson(body);
  }

  Future<void> confirmDirectUpiRefund(String orderId) async {
    await _apiClient.postJson('/v1/orders/$orderId/refunds/confirm');
  }

  Future<void> confirmPayment(
    String orderId, {
    required bool received,
    required String vendorId,
    String? note,
  }) async {
    await _apiClient.postJson(
      '/v1/orders/$orderId/payment-confirmations',
      body: {
        'role': 'vendor',
        'vendorId': vendorId,
        'outcome': received ? 'received' : 'denied',
        if (!received && note != null && note.isNotEmpty) 'reason': note,
      },
    );
  }
}
