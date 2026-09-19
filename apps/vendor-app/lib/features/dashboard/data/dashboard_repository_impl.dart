import '../../../core/network/api_client.dart';
import '../domain/vendor_dashboard.dart';

class DashboardRepositoryImpl {
  DashboardRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  Future<VendorDashboard> getDashboard() async {
    final body = await _apiClient.getJson('/v1/vendors/me/dashboard');
    return VendorDashboard.fromJson(body);
  }

  Future<List<VendorCoupon>> listCoupons() async {
    final body = await _apiClient.getJson('/v1/vendors/me/coupons');
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => VendorCoupon.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<VendorCoupon> createCoupon({
    required int discountPercent,
    required int minOrderMinor,
    String? code,
  }) async {
    final resolvedCode =
        code ??
        'SAVE$discountPercent${DateTime.now().millisecondsSinceEpoch % 100000}';
    final response = await _apiClient.postJson(
      '/v1/vendors/me/coupons',
      body: {
        'code': resolvedCode,
        'discountType': 'PERCENTAGE',
        'discountValue': discountPercent,
        'minimumOrderValue': minOrderMinor / 100,
      },
    );
    return VendorCoupon.fromJson(response);
  }

  Future<VendorCoupon> updateCouponActive({
    required String couponId,
    required bool isActive,
  }) async {
    final response = await _apiClient.patchJson(
      '/v1/vendors/me/coupons/$couponId',
      body: {'isActive': isActive},
    );
    return VendorCoupon.fromJson(response);
  }

  Future<void> deleteCoupon(String couponId) async {
    await _apiClient.deleteJson('/v1/vendors/me/coupons/$couponId');
  }
}
