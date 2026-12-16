import '../../../core/network/api_client.dart';
import '../domain/growth_ads.dart';

class GrowthAdsRepositoryImpl {
  GrowthAdsRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  Future<GrowthAdsSnapshot> loadSnapshot() async {
    final campaignsBody = await _apiClient.getJson('/v1/ads/campaigns');
    final rawCampaigns = campaignsBody['data'] as List<dynamic>? ?? [];
    final campaigns = <AdCampaign>[];

    var totalImpressions = 0;
    var totalClicks = 0;
    var totalSpentMinor = 0;

    for (final item in rawCampaigns) {
      final map = item as Map<String, dynamic>;
      final campaign = AdCampaign.fromJson(map);
      try {
        final analytics = await getAnalytics(campaign.id);
        campaigns.add(
          AdCampaign(
            id: campaign.id,
            title: campaign.title,
            status: campaign.status,
            metricsLabel:
                '${analytics.impressions} views · ${analytics.clicks} clicks',
            impressions: analytics.impressions,
            clicks: analytics.clicks,
            spentMinor: analytics.spentMinor,
            remainingBudgetMinor: analytics.remainingBudgetMinor,
            budgetMinor: analytics.budgetMinor,
            adType: campaign.adType,
            productId: campaign.productId,
            imageUrl: campaign.imageUrl,
            bannerColor: campaign.bannerColor,
            spendLabel:
                '₹${(analytics.spentMinor / 100).toStringAsFixed(0)} / ₹${(analytics.budgetMinor / 100).toStringAsFixed(0)} spent',
            progress: analytics.budgetMinor > 0
                ? analytics.spentMinor / analytics.budgetMinor
                : null,
          ),
        );
        totalImpressions += analytics.impressions;
        totalClicks += analytics.clicks;
        totalSpentMinor += analytics.spentMinor;
      } catch (_) {
        campaigns.add(campaign);
        totalSpentMinor += campaign.spentMinor;
      }
    }

    return GrowthAdsSnapshot(
      campaigns: campaigns,
      performance: [
        CampaignPerformanceMetric(
          valueLabel: _formatCount(totalImpressions),
          label: 'Impressions',
        ),
        CampaignPerformanceMetric(
          valueLabel: _formatCount(totalClicks),
          label: 'Clicks',
        ),
        CampaignPerformanceMetric(
          valueLabel: '₹${(totalSpentMinor / 100).toStringAsFixed(0)}',
          label: 'Amount Spent',
        ),
      ],
    );
  }

  Future<AdCampaign> getCampaign(String id) async {
    final body = await _apiClient.getJson('/v1/ads/campaigns/$id');
    return AdCampaign.fromJson(body);
  }

  Future<CampaignAnalytics> getAnalytics(String campaignId) async {
    final body = await _apiClient.getJson(
      '/v1/ads/campaigns/$campaignId/analytics',
    );
    return CampaignAnalytics.fromJson(body);
  }

  Future<String> createCampaign({
    required String name,
    required AdPromotionType adType,
    String? productId,
    String? categoryId,
    String? jobId,
    String? imageUrl,
    String? title,
    Map<String, dynamic>? design,
    required int budgetMinor,
    int? dailyBudgetMinor,
    required int bidAmountMinor,
    required DateTime startsAt,
    DateTime? endsAt,
  }) async {
    final response = await _apiClient.postJson(
      '/v1/ads/campaigns',
      body: {
        'name': name,
        'adType': adType.apiValue,
        'productId': ?productId,
        'categoryId': ?categoryId,
        'jobId': ?jobId,
        'imageUrl': ?imageUrl,
        'title': ?title,
        'design': ?design,
        'budgetMinor': budgetMinor,
        'dailyBudgetMinor': ?dailyBudgetMinor,
        'bidAmountMinor': bidAmountMinor,
        'startsAt': _toApiDateTime(startsAt),
        if (endsAt != null) 'endsAt': _toApiDateTime(endsAt),
        'submit': true,
      },
    );
    return (response['id'] as String?) ?? '';
  }

  Future<void> pauseCampaign(String id) async {
    await _apiClient.postJson('/v1/ads/campaigns/$id/pause');
  }

  Future<void> resumeCampaign(String id) async {
    await _apiClient.postJson('/v1/ads/campaigns/$id/resume');
  }

  String _toApiDateTime(DateTime value) {
    final utc = value.toUtc();
    final date = utc.toIso8601String().substring(0, 19);
    final ms = utc.millisecond.toString().padLeft(3, '0');
    return '$date.${ms}Z';
  }

  String _formatCount(int value) {
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return '$value';
  }

  Future<AdWallet> getWallet() async {
    final body = await _apiClient.getJson('/v1/ads/wallet');
    return AdWallet.fromJson(body);
  }

  Future<List<AdWalletTransaction>> getTransactions() async {
    final body = await _apiClient.getJson('/v1/ads/wallet/transactions');
    final rows = body['data'] as List<dynamic>? ?? [];
    return rows
        .map(
          (item) => AdWalletTransaction.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<AdWalletTopUpSession> createTopUp(int amountMinor) async {
    final idemKey =
        'ads-topup-$amountMinor-${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}';
    final body = await _apiClient.postJson(
      '/v1/ads/wallet/top-ups',
      headers: {'Idempotency-Key': idemKey},
      body: {'amountMinor': amountMinor},
    );
    return AdWalletTopUpSession.fromJson(body);
  }

  Future<AdWallet> verifyTopUp({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/ads/wallet/top-ups/verify',
      headers: {'Idempotency-Key': 'verify-$razorpayOrderId'},
      body: {
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
    return AdWallet.fromJson(body);
  }
}
