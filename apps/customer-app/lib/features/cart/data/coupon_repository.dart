import '../../../core/network/api_client.dart';

class ValidatedCoupon {
  const ValidatedCoupon({
    required this.code,
    required this.label,
    required this.discountMinor,
    this.discountType,
  });

  final String code;
  final String label;
  final int discountMinor;
  final String? discountType;

  factory ValidatedCoupon.fromJson(Map<String, dynamic> json) {
    return ValidatedCoupon(
      code: json['code'] as String,
      label: json['label'] as String? ?? json['code'] as String,
      discountMinor: (json['discountMinor'] as num?)?.toInt() ?? 0,
      discountType: json['discountType'] as String?,
    );
  }
}

class CouponRepository {
  CouponRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ValidatedCoupon> validate({
    required String code,
    required String vendorId,
    required int subtotalMinor,
    required String paymentMode,
    int deliveryFeeMinor = 0,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/coupons/validate',
      body: {
        'code': code.trim().toUpperCase(),
        'vendorId': vendorId,
        'subtotalMinor': subtotalMinor,
        'deliveryFeeMinor': deliveryFeeMinor,
        'paymentMode': paymentMode,
      },
    );
    return ValidatedCoupon.fromJson(body);
  }
}
