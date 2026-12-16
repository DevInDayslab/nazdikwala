/// Growth & Ads domain models.
library;

enum AdCampaignStatus {
  draft,
  pending,
  active,
  paused,
  completed,
  rejected;

  static AdCampaignStatus fromApi(String value) {
    switch (value.toUpperCase()) {
      case 'DRAFT':
        return AdCampaignStatus.draft;
      case 'PENDING':
        return AdCampaignStatus.pending;
      case 'ACTIVE':
        return AdCampaignStatus.active;
      case 'PAUSED':
        return AdCampaignStatus.paused;
      case 'COMPLETED':
      case 'ENDED':
        return AdCampaignStatus.completed;
      case 'REJECTED':
        return AdCampaignStatus.rejected;
      default:
        return AdCampaignStatus.draft;
    }
  }

  String get label {
    switch (this) {
      case AdCampaignStatus.draft:
        return 'Draft';
      case AdCampaignStatus.pending:
        return 'Pending';
      case AdCampaignStatus.active:
        return 'Active';
      case AdCampaignStatus.paused:
        return 'Paused';
      case AdCampaignStatus.completed:
        return 'Completed';
      case AdCampaignStatus.rejected:
        return 'Rejected';
    }
  }
}

enum AdPromotionType {
  vendor,
  product,
  category,
  job,
  banner;

  String get apiValue {
    switch (this) {
      case AdPromotionType.vendor:
        return 'SPONSORED_VENDOR';
      case AdPromotionType.product:
        return 'SPONSORED_PRODUCT';
      case AdPromotionType.category:
        return 'CATEGORY_BOOST';
      case AdPromotionType.job:
        return 'JOB_BOOST';
      case AdPromotionType.banner:
        return 'HOMEPAGE_BANNER';
    }
  }

  /// One line on what this campaign does, shown on its create page.
  String get description {
    switch (this) {
      case AdPromotionType.vendor:
        return 'Show your shop to people searching nearby.';
      case AdPromotionType.product:
        return 'Put one product in front of nearby shoppers.';
      case AdPromotionType.category:
        return 'Pin your shop at the top of a category.';
      case AdPromotionType.job:
        return 'Pin a job listing in Jobs Near You.';
      case AdPromotionType.banner:
        return 'A poster in the carousel at the top of the customer Home.';
    }
  }

  String get title {
    switch (this) {
      case AdPromotionType.vendor:
        return 'Promote Shop';
      case AdPromotionType.product:
        return 'Promote Product';
      case AdPromotionType.category:
        return 'Category Boost';
      case AdPromotionType.job:
        return 'Job Boost';
      case AdPromotionType.banner:
        return 'Homepage Banner';
    }
  }
}

class CampaignPerformanceMetric {
  const CampaignPerformanceMetric({
    required this.valueLabel,
    required this.label,
  });

  final String valueLabel;
  final String label;
}

class CampaignAnalytics {
  const CampaignAnalytics({
    required this.impressions,
    required this.clicks,
    required this.ctr,
    required this.spentMinor,
    required this.remainingBudgetMinor,
    required this.budgetMinor,
    this.status,
  });

  final int impressions;
  final int clicks;
  final double ctr;
  final int spentMinor;
  final int remainingBudgetMinor;
  final int budgetMinor;
  final String? status;

  factory CampaignAnalytics.fromJson(Map<String, dynamic> json) {
    return CampaignAnalytics(
      impressions: _asInt(json['impressions']),
      clicks: _asInt(json['clicks']),
      ctr: (json['ctr'] as num?)?.toDouble() ?? 0,
      spentMinor: _asInt(json['spentMinor']),
      remainingBudgetMinor: _asInt(json['remainingBudgetMinor']),
      budgetMinor: _asInt(json['budgetMinor']),
      status: json['status'] as String?,
    );
  }
}

class AdCampaign {
  const AdCampaign({
    required this.id,
    required this.title,
    required this.status,
    required this.metricsLabel,
    required this.impressions,
    required this.clicks,
    required this.spentMinor,
    required this.remainingBudgetMinor,
    required this.budgetMinor,
    this.adType,
    this.imageUrl,
    this.bannerColor,
    this.productId,
    this.dayProgressLabel,
    this.spendLabel,
    this.progress,
  });

  final String id;
  final String title;
  final AdCampaignStatus status;
  final String metricsLabel;
  final int impressions;
  final int clicks;
  final int spentMinor;
  final int remainingBudgetMinor;
  final int budgetMinor;
  final AdPromotionType? adType;
  final String? imageUrl;

  /// `#RRGGBB` of a designed banner, null for older ones.
  final String? bannerColor;
  final String? productId;
  final String? dayProgressLabel;
  final String? spendLabel;
  final double? progress;

  factory AdCampaign.fromJson(Map<String, dynamic> json) {
    final budgetMinor = _asInt(json['budgetMinor']);
    final spentMinor = _asInt(json['spentMinor']);
    final remaining = _asInt(json['remainingBudgetMinor']);
    final ad = json['ad'] as Map<String, dynamic>?;
    final adTypeRaw = ad?['adType'] as String?;
    final adType = adTypeRaw == 'SPONSORED_PRODUCT'
        ? AdPromotionType.product
        : adTypeRaw == 'CATEGORY_BOOST'
        ? AdPromotionType.category
        : adTypeRaw == 'JOB_BOOST'
        ? AdPromotionType.job
        : adTypeRaw == 'HOMEPAGE_BANNER'
        ? AdPromotionType.banner
        : adTypeRaw == 'SPONSORED_VENDOR'
        ? AdPromotionType.vendor
        : null;

    return AdCampaign(
      id: json['id'] as String? ?? '',
      title: json['name'] as String? ?? 'Campaign',
      status: AdCampaignStatus.fromApi(json['status'] as String? ?? 'DRAFT'),
      metricsLabel: 'Views and clicks update after impressions',
      impressions: 0,
      clicks: 0,
      spentMinor: spentMinor,
      remainingBudgetMinor: remaining,
      budgetMinor: budgetMinor,
      adType: adType,
      imageUrl: ad?['imageUrl'] as String?,
      bannerColor:
          (ad?['design'] as Map<String, dynamic>?)?['color'] as String?,
      productId: ad?['productId'] as String?,
      spendLabel:
          '₹${(spentMinor / 100).toStringAsFixed(0)} / ₹${(budgetMinor / 100).toStringAsFixed(0)} spent',
      progress: budgetMinor > 0 ? spentMinor / budgetMinor : null,
    );
  }
}

class GrowthAdsSnapshot {
  const GrowthAdsSnapshot({required this.performance, required this.campaigns});

  final List<CampaignPerformanceMetric> performance;
  final List<AdCampaign> campaigns;
}

class AdWalletTransaction {
  const AdWalletTransaction({
    required this.id,
    required this.type,
    required this.amountMinor,
    required this.description,
    required this.createdAt,
  });

  final String id;
  final String type;
  final int amountMinor;
  final String description;
  final DateTime createdAt;

  factory AdWalletTransaction.fromJson(Map<String, dynamic> json) {
    return AdWalletTransaction(
      id: json['id'] as String? ?? '',
      type: json['type'] as String? ?? '',
      amountMinor: _asInt(json['amountMinor']),
      description: json['description'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  bool get isCredit => type == 'CREDIT';

  int get amountRupees => (amountMinor / 100).round();
}

class AdWallet {
  const AdWallet({
    required this.walletId,
    required this.balanceMinor,
    this.currency = 'INR',
    this.transactions = const [],
  });

  final String walletId;
  final int balanceMinor;
  final String currency;
  final List<AdWalletTransaction> transactions;

  int get balanceRupees => (balanceMinor / 100).round();

  factory AdWallet.fromJson(Map<String, dynamic> json) {
    final rows = json['transactions'] as List<dynamic>? ?? [];
    return AdWallet(
      walletId: json['walletId'] as String? ?? '',
      balanceMinor: _asInt(json['balanceMinor']),
      currency: json['currency'] as String? ?? 'INR',
      transactions: rows
          .map(
            (item) =>
                AdWalletTransaction.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

class AdWalletTopUpSession {
  const AdWalletTopUpSession({
    required this.razorpayOrderId,
    required this.amountMinor,
    required this.keyId,
    this.captured = false,
  });

  final String razorpayOrderId;
  final int amountMinor;
  final String keyId;
  final bool captured;

  factory AdWalletTopUpSession.fromJson(Map<String, dynamic> json) {
    return AdWalletTopUpSession(
      razorpayOrderId: json['razorpayOrderId'] as String? ?? '',
      amountMinor: _asInt(json['amountMinor']),
      keyId: json['keyId'] as String? ?? '',
      captured: json['captured'] as bool? ?? false,
    );
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

/// Preview data for offline / widget tests.
abstract final class GrowthAdsPreviewData {
  static final snapshot = GrowthAdsSnapshot(
    performance: const [
      CampaignPerformanceMetric(valueLabel: '2.4K', label: 'Impressions'),
      CampaignPerformanceMetric(valueLabel: '186', label: 'Clicks'),
      CampaignPerformanceMetric(valueLabel: '₹450', label: 'Amount Spent'),
    ],
    campaigns: const [
      AdCampaign(
        id: 'search-boost-ac',
        title: 'Search Boost – AC Repair',
        status: AdCampaignStatus.active,
        metricsLabel: '1.2k Views · 14 Clicks',
        impressions: 1200,
        clicks: 14,
        spentMinor: 4500,
        remainingBudgetMinor: 5400,
        budgetMinor: 9900,
        spendLabel: '₹45 / ₹99 spent',
        progress: 45 / 99,
      ),
      AdCampaign(
        id: 'category-banner-groceries',
        title: 'Category Banner - Groceries',
        status: AdCampaignStatus.completed,
        metricsLabel: '3.8k Views · 210 Clicks',
        impressions: 3800,
        clicks: 210,
        spentMinor: 9900,
        remainingBudgetMinor: 0,
        budgetMinor: 9900,
      ),
    ],
  );

  static const wallet = AdWallet(
    walletId: 'preview-ad-wallet',
    balanceMinor: 25000,
    transactions: [],
  );
}
