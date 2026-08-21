/// Local preview models for Growth & Ads until wallet / campaign APIs are wired.

enum AdCampaignStatus { active, completed }

enum AdProductIntent { highIntent, brandAwareness }

class AdWalletSummary {
  const AdWalletSummary({required this.balanceLabel});

  final String balanceLabel;
}

class AdProductOffer {
  const AdProductOffer({
    required this.id,
    required this.title,
    required this.priceLabel,
    required this.tagLabel,
    required this.intent,
  });

  final String id;
  final String title;
  final String priceLabel;
  final String tagLabel;
  final AdProductIntent intent;
}

class CampaignPerformanceMetric {
  const CampaignPerformanceMetric({
    required this.valueLabel,
    required this.label,
  });

  final String valueLabel;
  final String label;
}

class AdCampaign {
  const AdCampaign({
    required this.id,
    required this.title,
    required this.status,
    required this.metricsLabel,
    this.dayProgressLabel,
    this.spendLabel,
    this.progress,
  });

  final String id;
  final String title;
  final AdCampaignStatus status;
  final String metricsLabel;
  final String? dayProgressLabel;
  final String? spendLabel;

  /// 0.0 – 1.0 spend/day progress for active campaigns.
  final double? progress;
}

class GrowthAdsSnapshot {
  const GrowthAdsSnapshot({
    required this.wallet,
    required this.products,
    required this.performance,
    required this.campaigns,
  });

  final AdWalletSummary wallet;
  final List<AdProductOffer> products;
  final List<CampaignPerformanceMetric> performance;
  final List<AdCampaign> campaigns;
}

/// Preview data matching the Growth & Ads design mock.
abstract final class GrowthAdsPreviewData {
  static const snapshot = GrowthAdsSnapshot(
    wallet: AdWalletSummary(balanceLabel: '₹500'),
    products: [
      AdProductOffer(
        id: 'top-search',
        title: 'Top Search Ad',
        priceLabel: '₹99/day',
        tagLabel: 'HIGH INTENT',
        intent: AdProductIntent.highIntent,
      ),
      AdProductOffer(
        id: 'category-dominator',
        title: 'Category Dominator',
        priceLabel: '₹249/3 days',
        tagLabel: 'BRAND AWARENESS',
        intent: AdProductIntent.brandAwareness,
      ),
    ],
    performance: [
      CampaignPerformanceMetric(valueLabel: '2.4K', label: 'Impressions'),
      CampaignPerformanceMetric(valueLabel: '186', label: 'Menu Opens'),
      CampaignPerformanceMetric(valueLabel: '24', label: 'WhatsApp Leads'),
    ],
    campaigns: [
      AdCampaign(
        id: 'search-boost-ac',
        title: 'Search Boost – AC Repair',
        status: AdCampaignStatus.active,
        metricsLabel: '1.2k Views · 14 Clicks',
        dayProgressLabel: 'Day 4 of 7',
        spendLabel: '₹45 / ₹99 spent',
        progress: 45 / 99,
      ),
      AdCampaign(
        id: 'category-banner-groceries',
        title: 'Category Banner - Groceries',
        status: AdCampaignStatus.completed,
        metricsLabel: '3.8k Views · 210 Clicks',
      ),
    ],
  );
}
