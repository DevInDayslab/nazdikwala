import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/api_client.dart';

class BillingBabaLinkPreview {
  const BillingBabaLinkPreview({
    required this.linkChallengeId,
    required this.challengeCode,
    required this.businessDisplayName,
    required this.billingBabaBusinessId,
    required this.expiresAt,
  });

  final String linkChallengeId;
  final String challengeCode;
  final String businessDisplayName;
  final String billingBabaBusinessId;
  final DateTime expiresAt;

  factory BillingBabaLinkPreview.fromJson(Map<String, dynamic> json) {
    final code = json['challenge_code'] as String? ?? '';
    return BillingBabaLinkPreview(
      linkChallengeId: json['link_challenge_id'] as String,
      challengeCode: code,
      businessDisplayName:
          json['business_display_name'] as String? ?? 'Billing Baba business',
      billingBabaBusinessId: json['billing_baba_business_id'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String),
    );
  }
}

class BillingBabaIntegrationStatus {
  const BillingBabaIntegrationStatus({
    required this.connected,
    this.status,
    this.integrationId,
    this.externalStoreId,
    this.billingBabaBusinessId,
    this.billingBabaBusinessName,
    this.billingBabaBusinessLogoUrl,
    this.linkedAt,
    this.lastSyncAt,
    this.lastError,
    this.linkHealth,
    this.syncStatusMessage,
    this.vendorRotateEnabled = false,
    this.autoMarkOutOfStockWhenZero = false,
  });

  final bool connected;
  final String? status;
  final String? integrationId;
  final String? externalStoreId;
  final String? billingBabaBusinessId;
  final String? billingBabaBusinessName;
  final String? billingBabaBusinessLogoUrl;
  final String? linkedAt;
  final String? lastSyncAt;
  final String? lastError;
  final String? linkHealth;
  final String? syncStatusMessage;
  final bool vendorRotateEnabled;
  final bool autoMarkOutOfStockWhenZero;

  String? get displayBusinessName {
    final name = billingBabaBusinessName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return null;
  }

  static String? _businessNameFromSettings(dynamic settings) {
    if (settings is! Map) return null;
    final raw = settings['billing_baba_business_display_name'];
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  static String? _businessLogoFromSettings(dynamic settings) {
    if (settings is! Map) return null;
    final raw = settings['billing_baba_business_logo_url'];
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  static bool _autoMarkFromSettings(dynamic settings) {
    if (settings is! Map) return false;
    return settings['auto_mark_out_of_stock_when_zero'] == true;
  }

  factory BillingBabaIntegrationStatus.fromJson(Map<String, dynamic> json) {
    final settings = json['settings'];
    return BillingBabaIntegrationStatus(
      connected: json['connected'] as bool? ?? false,
      status: json['status'] as String?,
      integrationId: json['integration_id'] as String?,
      externalStoreId:
          json['external_store_id'] as String? ?? json['externalStoreId'] as String?,
      billingBabaBusinessId: json['billing_baba_business_id'] as String?,
      billingBabaBusinessName:
          json['billing_baba_business_name'] as String? ??
              _businessNameFromSettings(settings),
      billingBabaBusinessLogoUrl:
          json['billing_baba_business_logo_url'] as String? ??
              _businessLogoFromSettings(settings),
      linkedAt: json['linked_at'] as String?,
      lastSyncAt: json['last_sync_at'] as String? ?? json['lastSyncAt'] as String?,
      lastError: json['last_error'] as String? ?? json['lastError'] as String?,
      linkHealth: json['link_health'] as String?,
      syncStatusMessage: json['sync_status_message'] as String?,
      vendorRotateEnabled: json['vendor_rotate_enabled'] == true,
      autoMarkOutOfStockWhenZero: _autoMarkFromSettings(settings),
    );
  }
}

class BillingBabaCredentialsRotateResult {
  const BillingBabaCredentialsRotateResult({
    required this.graceExpiresAt,
    this.partnerSecret,
  });

  final String graceExpiresAt;
  final String? partnerSecret;
}

class BillingBabaIntegrationRepository {
  BillingBabaIntegrationRepository(this._apiClient);

  final ApiClient _apiClient;
  static const _uuid = Uuid();

  Map<String, dynamic> _normalize(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return body;
  }

  Future<BillingBabaIntegrationStatus> getStatus() async {
    final body = await _apiClient.getJson(
      '/v1/vendors/me/integrations/billing-baba/status',
    );
    return BillingBabaIntegrationStatus.fromJson(_normalize(body));
  }

  Future<List<Map<String, dynamic>>> fetchAllCatalogImportCandidateRows({
    int pageSize = 100,
  }) async {
    final rows = <Map<String, dynamic>>[];
    String? cursor;
    for (;;) {
      final payload = await listCatalogImportCandidates(
        limit: pageSize,
        cursor: cursor,
      );
      final raw = payload['data'];
      if (raw is List) {
        for (final row in raw) {
          if (row is Map) {
            rows.add(Map<String, dynamic>.from(row));
          }
        }
      }
      final next = (payload['next_cursor'] as String?)?.trim();
      if (next == null || next.isEmpty) {
        break;
      }
      cursor = next;
    }
    return rows;
  }

  Future<Map<String, dynamic>> listCatalogImportCandidates({
    int limit = 100,
    String? cursor,
  }) async {
    final query = <String, String>{'limit': '$limit'};
    if (cursor != null) {
      query['cursor'] = cursor;
    }
    final body = await _apiClient.getJson(
      '/v1/vendors/me/integrations/billing-baba/catalog/import-candidates',
      queryParameters: query,
    );
    return _normalize(body);
  }

  Future<Map<String, dynamic>> importCatalogProducts({
    required List<Map<String, dynamic>> items,
  }) async {
    final key = _uuid.v4();
    final body = await _apiClient.postJson(
      '/v1/vendors/me/integrations/billing-baba/catalog/import',
      body: {
        'schema_version': 1,
        'idempotency_key': key,
        'items': items,
      },
      headers: {'Idempotency-Key': key},
      receiveTimeout: const Duration(seconds: 120),
    );
    return _normalizeCatalogImportResult(body);
  }

  /// Merges `{ data: … }` envelopes without dropping top-level `created` /
  /// `imported_count` fields some gateways echo alongside the wrapper.
  Map<String, dynamic> _normalizeCatalogImportResult(Map<String, dynamic> body) {
    final wrapped = body['data'];
    if (wrapped is! Map<String, dynamic>) {
      return body;
    }
    final merged = Map<String, dynamic>.from(wrapped);
    final topCreated = body['created'];
    if (topCreated is List) {
      merged['created'] = topCreated;
    }
    final created = merged['created'];
    if (created is List) {
      merged['imported_count'] = created.length;
    } else if (merged['imported_count'] == null && body['imported_count'] != null) {
      merged['imported_count'] = body['imported_count'];
    }
    return merged;
  }

  Future<BillingBabaIntegrationStatus> resync() async {
    final key = _uuid.v4();
    final body = await _apiClient.postJson(
      '/v1/vendors/me/integrations/billing-baba/resync',
      body: {
        'schema_version': 1,
        'idempotency_key': key,
      },
      headers: {'Idempotency-Key': key},
    );
    return BillingBabaIntegrationStatus.fromJson(_normalize(body));
  }

  Future<BillingBabaLinkPreview> linkPreview({
    String? linkChallengeId,
    String? challengeCode,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/vendors/me/integrations/billing-baba/link/preview',
      body: {
        'schema_version': 1,
        'link_challenge_id': ?linkChallengeId,
        'challenge_code': ?challengeCode,
      },
    );
    final json = _normalize(body);
    if (challengeCode != null &&
        (json['challenge_code'] == null || '${json['challenge_code']}'.isEmpty)) {
      json['challenge_code'] = challengeCode;
    }
    return BillingBabaLinkPreview.fromJson(json);
  }

  Future<Map<String, dynamic>> completeLink({
    required String linkChallengeId,
    required String challengeCode,
    String? idempotencyKey,
  }) async {
    final key = idempotencyKey ?? _uuid.v4();
    final body = await _apiClient.postJson(
      '/v1/vendors/me/integrations/billing-baba/link/complete',
      body: {
        'schema_version': 1,
        'link_challenge_id': linkChallengeId,
        'challenge_code': challengeCode,
        'idempotency_key': key,
      },
      headers: {'Idempotency-Key': key},
    );
    return _normalize(body);
  }

  Future<void> disconnect() async {
    final key = _uuid.v4();
    await _apiClient.postJson(
      '/v1/vendors/me/integrations/billing-baba/disconnect',
      body: {
        'schema_version': 1,
        'idempotency_key': key,
      },
    );
  }

  Future<void> reconnect() async {
    final key = _uuid.v4();
    await _apiClient.postJson(
      '/v1/vendors/me/integrations/billing-baba/reconnect',
      body: {
        'schema_version': 1,
        'idempotency_key': key,
      },
    );
  }

  Future<void> pingPartner() async {
    await _apiClient.postJson(
      '/v1/vendors/me/integrations/billing-baba/partner/ping',
      body: {'schema_version': 1},
    );
  }

  Future<Map<String, dynamic>> patchSettings({
    bool? autoMarkOutOfStockWhenZero,
    String? defaultMarketplacePricingSource,
  }) async {
    final key = _uuid.v4();
    final body = <String, dynamic>{
      'schema_version': 1,
      'idempotency_key': key,
    };
    if (autoMarkOutOfStockWhenZero != null) {
      body['auto_mark_out_of_stock_when_zero'] = autoMarkOutOfStockWhenZero;
    }
    if (defaultMarketplacePricingSource != null) {
      body['default_marketplace_pricing_source'] =
          defaultMarketplacePricingSource;
    }
    final response = await _apiClient.patchJson(
      '/v1/vendors/me/integrations/billing-baba/settings',
      body: body,
    );
    return _normalize(response);
  }

  Future<BillingBabaCredentialsRotateResult> rotateCredentials() async {
    final key = _uuid.v4();
    final body = await _apiClient.postJson(
      '/v1/vendors/me/integrations/billing-baba/credentials/rotate',
      body: {
        'schema_version': 1,
        'idempotency_key': key,
      },
      headers: {'Idempotency-Key': key},
    );
    final json = _normalize(body);
    return BillingBabaCredentialsRotateResult(
      graceExpiresAt: json['grace_expires_at'] as String? ?? '',
      partnerSecret: json['partner_secret'] as String?,
    );
  }
}

final billingBabaIntegrationRepositoryProvider =
    Provider<BillingBabaIntegrationRepository>((ref) {
  return BillingBabaIntegrationRepository(ref.watch(apiClientProvider));
});
