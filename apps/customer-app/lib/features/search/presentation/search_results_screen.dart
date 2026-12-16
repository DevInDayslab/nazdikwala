import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/presentation/service_detail_screen.dart';
import '../../../core/config/platform_features.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../ads/application/ad_provider.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../../home/presentation/widgets/home_search_bar.dart';
import '../../home/presentation/widgets/home_search_results_window.dart';
import '../../products/presentation/product_navigation.dart';
import '../../profile/application/profile_provider.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../application/search_provider.dart';
import '../data/search_models.dart';
import 'widgets/search_discovery_pane.dart';

/// Search on a page of its own: type or speak, results fill the screen.
class SearchResultsScreen extends ConsumerStatefulWidget {
  const SearchResultsScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  late final _controller = TextEditingController(text: widget.initialQuery);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Providers can't change while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialQuery.isEmpty) {
        ref.read(homeDebouncedSearchQueryProvider.notifier).clear();
        _focus.requestFocus();
      } else {
        _submit(widget.initialQuery);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    ref.read(homeDebouncedSearchQueryProvider.notifier).setQuery(value);
  }

  void _submit(String query) {
    final trimmed = query.trim();
    _controller
      ..text = trimmed
      ..selection = TextSelection.collapsed(offset: trimmed.length);
    ref
        .read(homeDebouncedSearchQueryProvider.notifier)
        .setQueryImmediate(trimmed);
    if (trimmed.isEmpty) return;
    _focus.unfocus();
    unawaited(ref.read(searchProvider.notifier).rememberRecent(trimmed));
  }

  void _onResultTap(SearchResultItem item) {
    _focus.unfocus();
    if (item.adId != null) {
      unawaited(ref.read(adTrackingProvider).trackClick(item.adId!));
    }
    final provider = item.serviceVendor;
    if (provider != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ServiceDetailScreen(vendor: provider),
        ),
      );
      return;
    }
    final productId = item.productId;
    if (productId != null && productId.isNotEmpty) {
      openProductDetail(context, productId);
      return;
    }
    final shopId = item.shopId;
    if (shopId != null && shopId.isNotEmpty) {
      openShopDetail(context, shopId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            VGapPx(8),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
              child: SizedBox(
                height: HomeSearchBar.heightFor(context),
                child: HomeSearchBar(
                  sideInset: 0,
                  onBack: () => context.canPop()
                      ? context.pop()
                      : context.go(AppRoutes.home),
                  controller: _controller,
                  focusNode: _focus,
                  onChanged: _onChanged,
                  onSubmitted: _submit,
                ),
              ),
            ),
            VGapPx(8),
            Divider(height: r.rh(1), color: AppColors.border),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller,
      builder: (context, value, _) {
        final query = value.text.trim();
        if (query.isEmpty) {
          return SearchDiscoveryPane(
            params: exploreDiscoveryParams,
            onQuery: _submit,
            onCategory: (category) {
              final route = category.route;
              if (route != null) {
                context.push(route);
              } else if (category.query case final next?) {
                _submit(next);
              }
            },
            onSeeAllSellers: () => context.push(
              ref.read(isPremiumProvider) || !canBuyPremium
                  ? AppRoutes.shopsNearYou
                  : AppRoutes.profilePremium,
            ),
          );
        }

        return Consumer(
          builder: (context, ref, _) {
            final debounced = ref.watch(homeDebouncedSearchQueryProvider);
            final results = debounced.isEmpty
                ? null
                : ref.watch(searchResultsProvider(debounced));
            final isPremium = ref.watch(isPremiumProvider);
            return HomeSearchResultsWindow(
              fullPage: true,
              query: query,
              results:
                  results?.maybeWhen(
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
                  const [],
              isLoading:
                  debounced != query ||
                  (results != null && results.isLoading && !results.hasValue),
              errorMessage: results?.hasError == true
                  ? results!.error.toString()
                  : null,
              showPremiumUpsell:
                  !isPremium &&
                  (results?.maybeWhen(
                        data: (result) => result.hasMoreShops,
                        orElse: () => false,
                      ) ??
                      false),
              onUnlockPremium: () => context.push(AppRoutes.profilePremium),
              onResultTap: _onResultTap,
            );
          },
        );
      },
    );
  }
}
