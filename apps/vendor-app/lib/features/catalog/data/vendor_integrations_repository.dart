import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

class BillingBabaIntegrationStatus {
  const BillingBabaIntegrationStatus({
    required this.connected,
    this.status,
    this.externalStoreId,
    this.lastSyncAt,
    this.lastError,
    this.message,
  });

  final bool connected;
  final String? status;
  final String? externalStoreId;
  final String? lastSyncAt;
  final String? lastError;
  final String? message;

  factory BillingBabaIntegrationStatus.fromJson(Map<String, dynamic> json) {
    return BillingBabaIntegrationStatus(
      connected: json['connected'] as bool? ?? false,
      status: json['status'] as String?,
      externalStoreId: json['externalStoreId'] as String?,
      lastSyncAt: json['lastSyncAt'] as String?,
      lastError: json['lastError'] as String?,
      message: json['message'] as String?,
    );
  }
}

class VendorIntegrationsRepository {
  VendorIntegrationsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<BillingBabaIntegrationStatus> connectBillingBaba({
    String? externalStoreId,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/vendors/me/integrations/billing-baba/connect',
      body: {
        if (externalStoreId != null) 'externalStoreId': externalStoreId,
      },
    );
    return BillingBabaIntegrationStatus.fromJson(body);
  }

  Future<BillingBabaIntegrationStatus> getBillingBabaStatus() async {
    final body = await _apiClient.getJson(
      '/v1/vendors/me/integrations/billing-baba',
    );
    return BillingBabaIntegrationStatus.fromJson(body);
  }
}

final vendorIntegrationsRepositoryProvider =
    Provider<VendorIntegrationsRepository>((ref) {
  return VendorIntegrationsRepository(ref.watch(apiClientProvider));
});
