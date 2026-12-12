import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../data/ad_repository_impl.dart';
import '../domain/ad_placement.dart';

final adRepositoryProvider = Provider<AdRepository>((ref) {
  return AdRepositoryImpl(ref.watch(apiClientProvider));
});

typedef HomeAdsParams = ({double? lat, double? lng, String? categoryId});

final homeAdPlacementsProvider =
    FutureProvider.family<List<AdPlacement>, HomeAdsParams>((
      ref,
      params,
    ) async {
      if (!AppConfig.useApi) return const [];
      return ref
          .watch(adRepositoryProvider)
          .getHomePlacements(
            lat: params.lat,
            lng: params.lng,
            categoryId: params.categoryId,
          );
    });

typedef SearchAdsParams = ({
  double? lat,
  double? lng,
  String query,
  String? categoryId,
});

final searchAdPlacementsProvider =
    FutureProvider.family<List<AdPlacement>, SearchAdsParams>((
      ref,
      params,
    ) async {
      if (!AppConfig.useApi || params.query.trim().isEmpty) return const [];
      return ref
          .watch(adRepositoryProvider)
          .getSearchPlacements(
            lat: params.lat,
            lng: params.lng,
            query: params.query,
            categoryId: params.categoryId,
          );
    });

typedef CategoryAdsParams = ({
  double? lat,
  double? lng,
  String? categoryId,
  String? category,
});

final categoryAdPlacementsProvider =
    FutureProvider.family<List<AdPlacement>, CategoryAdsParams>((
      ref,
      params,
    ) async {
      if (!AppConfig.useApi) return const [];
      if ((params.categoryId == null || params.categoryId!.isEmpty) &&
          (params.category == null || params.category!.isEmpty)) {
        return const [];
      }
      return ref
          .watch(adRepositoryProvider)
          .getCategoryPlacements(
            lat: params.lat,
            lng: params.lng,
            categoryId: params.categoryId,
            category: params.category,
          );
    });

final adTrackingProvider = Provider<AdTrackingService>((ref) {
  return AdTrackingService(ref.watch(adRepositoryProvider));
});

class AdTrackingService {
  AdTrackingService(this._repository);

  final AdRepository _repository;
  final Set<String> _impressed = {};

  Future<void> trackImpression(String adId) async {
    if (!AppConfig.useApi || _impressed.contains(adId)) return;
    _impressed.add(adId);
    try {
      await _repository.recordImpression(adId);
    } catch (_) {}
  }

  Future<void> trackClick(String adId) async {
    if (!AppConfig.useApi) return;
    try {
      await _repository.recordClick(adId);
    } catch (_) {}
  }
}
