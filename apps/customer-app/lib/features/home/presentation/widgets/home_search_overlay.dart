import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../discovery/application/discovery_provider.dart';
import '../../../discovery/data/vendor_ui_mapper.dart';
import '../../../profile/application/profile_provider.dart';
import '../../../search/application/search_provider.dart';
import '../../../search/data/search_models.dart';
import 'home_search_results_window.dart';

class HomeSearchOverlay extends ConsumerWidget {
  const HomeSearchOverlay({
    super.key,
    required this.layerLink,
    required this.controller,
    required this.onClose,
    required this.onResultTap,
  });

  final LayerLink layerLink;
  final TextEditingController controller;
  final VoidCallback onClose;
  final ValueChanged<SearchResultItem> onResultTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final liveQuery = value.text.trim();
        if (liveQuery.isEmpty) {
          return const SizedBox.shrink();
        }

        final debouncedQuery = ref.watch(homeDebouncedSearchQueryProvider);
        final awaitingDebounce =
            debouncedQuery != liveQuery && liveQuery.isNotEmpty;
        final searchResults = debouncedQuery.isEmpty
            ? null
            : ref.watch(searchResultsProvider(debouncedQuery));
        final isPremium = ref.watch(isPremiumProvider);
        final r = context.r;

        return CompositedTransformFollower(
          link: layerLink,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomCenter,
          followerAnchor: Alignment.topCenter,
          offset: Offset(0, r.rh(8)),
          child: SizedBox(
            width: MediaQuery.sizeOf(context).width,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
              child: HomeSearchResultsWindow(
                query: liveQuery,
                results:
                    searchResults?.maybeWhen(
                      data: (result) => mergeSearchShopResults(
                        products: result.products
                            .map(VendorUiMapper.toSearchResultFromProduct)
                            .toList(),
                        vendors: result.vendors
                            .map(VendorUiMapper.toSearchResultFromVendor)
                            .toList(),
                        capUniqueShops: !isPremium,
                      ),
                      orElse: () => const <SearchResultItem>[],
                    ) ??
                    const <SearchResultItem>[],
                isLoading: searchResults == null
                    ? awaitingDebounce
                    : searchResults.isLoading && !searchResults.hasValue,
                errorMessage: searchResults?.hasError == true
                    ? searchResults!.error.toString()
                    : null,
                showPremiumUpsell:
                    !isPremium &&
                    (searchResults?.maybeWhen(
                          data: (result) => result.hasMoreShops,
                          orElse: () => false,
                        ) ??
                        false),
                onUnlockPremium: () => context.push(AppRoutes.profilePremium),
                onClose: onClose,
                onResultTap: onResultTap,
              ),
            ),
          ),
        );
      },
    );
  }
}
