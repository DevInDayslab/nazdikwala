import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/routing/routes.dart';
import '../../../discovery/application/discovery_provider.dart';
import '../../../discovery/data/vendor_ui_mapper.dart';
import '../../../home/data/home_feed_models.dart';
import '../../application/search_provider.dart';
import '../../data/search_mock_data.dart';
import '../../data/search_models.dart';
import 'search_body.dart';

/// What a search page shows before anything is typed: recents, trending,
/// popular categories and nearby sellers. Shared by Explore and Home search.
class SearchDiscoveryPane extends ConsumerWidget {
  const SearchDiscoveryPane({
    super.key,
    required this.params,
    required this.onQuery,
    required this.onCategory,
    required this.onSeeAllSellers,
  });

  /// Which nearby sellers to suggest.
  final DiscoveryQueryParams params;
  final ValueChanged<String> onQuery;
  final ValueChanged<SearchPopularCategory> onCategory;
  final VoidCallback onSeeAllSellers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.read(searchProvider.notifier);
    return SearchDiscoveryBody(
      recentSearches: ref.watch(searchProvider).recentSearches,
      suggestedSellers: ref
          .watch(discoveryResultProvider(params))
          .maybeWhen(
            data: (result) => result.vendors
                .take(6)
                .map(VendorUiMapper.toHomeSeller)
                .toList(),
            orElse: () => const <HomeSellerItem>[],
          ),
      trending: AppConfig.useApi
          ? ref
                .watch(searchTrendingProvider)
                .maybeWhen(
                  data: (tags) => tags,
                  orElse: () => const <SearchTrendingTag>[],
                )
          : SearchMockData.trending,
      popularCategories: _popularCategories(ref),
      onRecentSelect: onQuery,
      onRecentRemove: search.removeRecent,
      onClearRecents: search.clearRecents,
      onTrendingSelect: (tag) => onQuery(tag.query),
      onPopularSelect: onCategory,
      onSuggestedSeeAll: onSeeAllSellers,
    );
  }

  List<SearchPopularCategory> _popularCategories(WidgetRef ref) {
    if (!AppConfig.useApi) return SearchMockData.popularCategories;
    return ref
        .watch(discoveryCategoriesProvider(null))
        .maybeWhen(
          data: (items) {
            if (items.isEmpty) return SearchMockData.popularCategories;
            return items.map((category) {
              final tile = VendorUiMapper.toCategoryTile(category);
              return SearchPopularCategory(
                id: category.id,
                label: category.name,
                icon: tile.placeholderIcon,
                iconColor: tile.backgroundColor.withValues(alpha: 1),
                iconBgColor: tile.backgroundColor,
                query: category.name,
                route: '${AppRoutes.shopsNearYou}?category=${category.slug}',
              );
            }).toList();
          },
          orElse: () => SearchMockData.popularCategories,
        );
  }
}
