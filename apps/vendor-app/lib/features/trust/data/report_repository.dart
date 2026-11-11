import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

enum CustomerReportReasonApi {
  fraud('fraud'),
  harassment('harassment'),
  other('other');

  const CustomerReportReasonApi(this.apiValue);
  final String apiValue;
}

class ReportRepository {
  ReportRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<void> createCustomerReport({
    required CustomerReportReasonApi reason,
    String? reportedUserId,
    String? orderId,
    String? details,
  }) async {
    await _apiClient.postJson(
      '/v1/reports',
      body: {
        'reportedUserId': ?reportedUserId,
        'orderId': ?orderId,
        'reason': reason.apiValue,
        if (details != null && details.isNotEmpty) 'details': details,
      },
    );
  }
}

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository(ref.watch(apiClientProvider));
});
