import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../data/growth_ads_repository_impl.dart';
import '../domain/growth_ads.dart';

final growthAdsRepositoryProvider = Provider<GrowthAdsRepositoryImpl>(
  (ref) => GrowthAdsRepositoryImpl(ref.watch(apiClientProvider)),
);

final growthAdsProvider = FutureProvider<GrowthAdsSnapshot>((ref) async {
  if (!AppConfig.useApi) {
    return GrowthAdsPreviewData.snapshot;
  }
  return ref.watch(growthAdsRepositoryProvider).loadSnapshot();
});

final campaignAnalyticsProvider =
    FutureProvider.family<CampaignAnalytics, String>((ref, campaignId) async {
  return ref.watch(growthAdsRepositoryProvider).getAnalytics(campaignId);
});

final adWalletProvider = FutureProvider<AdWallet>((ref) async {
  if (!AppConfig.useApi) {
    return GrowthAdsPreviewData.wallet;
  }
  return ref.watch(growthAdsRepositoryProvider).getWallet();
});

Future<void> createAdCampaign(
  WidgetRef ref, {
  required String name,
  required AdPromotionType adType,
  String? productId,
  required int budgetRupees,
  int? dailyBudgetRupees,
  required int bidRupees,
  required DateTime startsAt,
  DateTime? endsAt,
}) async {
  final repository = ref.read(growthAdsRepositoryProvider);
  await repository.createCampaign(
    name: name,
    adType: adType,
    productId: productId,
    budgetMinor: budgetRupees * 100,
    dailyBudgetMinor: dailyBudgetRupees != null ? dailyBudgetRupees * 100 : null,
    bidAmountMinor: bidRupees * 100,
    startsAt: startsAt,
    endsAt: endsAt,
  );
  ref.invalidate(growthAdsProvider);
}
