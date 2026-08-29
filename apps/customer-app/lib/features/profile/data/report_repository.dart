import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

enum ShopReportReasonApi {
  fraud('fraud'),
  fakeListing('fake_listing'),
  poorService('poor_service'),
  wrongItems('wrong_items'),
  harassment('harassment'),
  other('other');

  const ShopReportReasonApi(this.apiValue);
  final String apiValue;
}

class ReportRepository {
  ReportRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<void> createReport({
    required ShopReportReasonApi reason,
    String? vendorId,
    String? productId,
    String? orderId,
    String? details,
  }) async {
    await _apiClient.postJson(
      '/v1/reports',
      body: {
        if (vendorId != null) 'vendorId': vendorId,
        if (productId != null) 'productId': productId,
        if (orderId != null) 'orderId': orderId,
        'reason': reason.apiValue,
        if (details != null && details.isNotEmpty) 'details': details,
      },
    );
  }
}

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository(ref.watch(apiClientProvider));
});
