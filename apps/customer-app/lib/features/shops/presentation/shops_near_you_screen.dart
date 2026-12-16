import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../../ads/application/ad_provider.dart';
import '../../ads/data/ad_ui_mapper.dart';
import '../../discovery/presentation/premium_upsell_pill.dart';
import '../../../core/config/platform_features.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/application/discovery_radius.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../../discovery/presentation/premium_radius_chips.dart';
import '../../home/presentation/widgets/home_search_bar.dart';
import '../../home/presentation/widgets/home_search_overlay.dart';
import '../../products/presentation/product_navigation.dart';
import '../../profile/application/profile_provider.dart';
import '../../search/application/search_provider.dart';
import '../../search/data/search_models.dart';
import '../data/shops_mock_data.dart';
import '../data/shops_models.dart';
import 'widgets/shops_cards.dart';
import 'widgets/shops_filter_chips.dart';
import 'widgets/shops_header_widgets.dart';
import 'shop_navigation.dart';
import '../../discovery/data/discovery_models.dart';

class ShopsNearYouScreen extends ConsumerStatefulWidget {
  const ShopsNearYouScreen({
    super.key,
    this.initialCategorySlug,
    this.initialLateNight = false,
  });

  final String? initialCategorySlug;
  final bool initialLateNight;

  @override
  ConsumerState<ShopsNearYouScreen> createState() => _ShopsNearYouScreenState();
}

class _ShopsNearYouScreenState extends ConsumerState<ShopsNearYouScreen> {
  ShopsFilterType _selectedFilter = ShopsFilterType.nearby;
  bool _openNowSelected = false;
  bool _lateNightSelected = false;
  bool _underOneKmSelected = false;
  bool _minRatingSelected = false;
  bool _didAutoRetry = false;
  static const _pageSize = 20;
  int _limit = _pageSize;

  /// Kept on screen while a longer list loads.
  DiscoveryResult? _lastResult;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocus;
  final LayerLink _searchLayerLink = LayerLink();

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocus = FocusNode();
    if (widget.initialLateNight) {
      _lateNightSelected = true;
    }
    Future.microtask(() => ref.read(geoLocationProvider.future));
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    ref.read(homeDebouncedSearchQueryProvider.notifier).setQuery(value);
  }

  Future<void> _submitSearch(String query) {
    final trimmed = query.trim();
    _searchController
      ..text = trimmed
      ..selection = TextSelection.collapsed(offset: trimmed.length);
    ref
        .read(homeDebouncedSearchQueryProvider.notifier)
        .setQueryImmediate(trimmed);
    if (trimmed.isEmpty) {
      return Future.value();
    }
    _searchFocus.unfocus();
    return ref.read(searchProvider.notifier).rememberRecent(trimmed);
  }

  void _clearSearch() {
    _searchController.clear();
    _searchFocus.unfocus();
    ref.read(homeDebouncedSearchQueryProvider.notifier).clear();
  }

  void _onSearchResultTap(SearchResultItem item) {
    _searchFocus.unfocus();
    if (item.adId != null) {
      unawaited(ref.read(adTrackingProvider).trackClick(item.adId!));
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

  Set<ShopsQuickFilterType> get _selectedQuickFilters {
    return {
      if (_openNowSelected) ShopsQuickFilterType.openNow,
      if (_underOneKmSelected) ShopsQuickFilterType.underOneKm,
      if (_lateNightSelected) ShopsQuickFilterType.lateNight,
      if (_minRatingSelected) ShopsQuickFilterType.ratingAbove4,
    };
  }

  void _onQuickFilterSelected(ShopsQuickFilterType value) {
    setState(() {
      switch (value) {
        case ShopsQuickFilterType.quickFilters:
          _openNowSelected = false;
          _lateNightSelected = false;
          _underOneKmSelected = false;
          _minRatingSelected = false;
        case ShopsQuickFilterType.openNow:
          _openNowSelected = !_openNowSelected;
        case ShopsQuickFilterType.underOneKm:
          _underOneKmSelected = !_underOneKmSelected;
        case ShopsQuickFilterType.lateNight:
          _lateNightSelected = !_lateNightSelected;
        case ShopsQuickFilterType.ratingAbove4:
          _minRatingSelected = !_minRatingSelected;
      }
    });
  }

  DiscoveryQueryParams get _queryParams {
    final isPremium = ref.watch(isPremiumProvider);
    var params = shopsDiscoveryParams.copyWith(
      category: widget.initialCategorySlug,
      radiusMeters: clientDiscoveryRadius(
        isPremium: isPremium,
        premiumRadiusMeters: ref.watch(premiumRadiusMetersProvider),
      ),
    );

    switch (_selectedFilter) {
      case ShopsFilterType.topRated:
        params = params.copyWith(sortBy: 'topRated');
      case ShopsFilterType.nearby:
      case ShopsFilterType.favorites:
      case ShopsFilterType.deals:
        break;
    }

    // Favourites and deals are filtered on the phone, so they need every shop.
    final filtersLocally =
        _selectedFilter == ShopsFilterType.favorites ||
        _selectedFilter == ShopsFilterType.deals;
    params = params.copyWith(
      limit: filtersLocally ? kDiscoveryPageLimit : _limit,
    );

    if (_openNowSelected) params = params.copyWith(openNow: true);
    if (_lateNightSelected) params = params.copyWith(lateNight: true);
    if (_underOneKmSelected) params = params.copyWith(radiusMeters: 1000);
    if (_minRatingSelected) params = params.copyWith(minRating: 4.0);

    return params;
  }

  Future<void> _refreshShops() {
    return refreshDiscovery(ref, params: _queryParams);
  }

  String get _title => switch (widget.initialCategorySlug) {
    'hotels-stays' || 'pg-rooms' => 'Hotels & Stays',
    'restaurant-food' => 'Food Near You',
    _ => _lateNightSelected ? 'Late Night Deals' : 'Shops Near You',
  };

  Widget _buildHeader(AppResponsive r) {
    return Padding(
      padding: r.headerPadding(),
      child: Row(
        children: [
          AppBackButton(
            onPressed: () {
              if (_searchController.text.trim().isNotEmpty) {
                _clearSearch();
                return;
              }
              popOrGoHome(context);
            },
          ),
          SizedBox(width: r.headerBackGap),
          Expanded(
            child: Text(
              _title,
              style: GoogleFonts.figtree(
                fontSize: context.r.sp(22),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopFeed({
    required AppResponsive r,
    required List<ShopItem> sponsored,
    required List<ShopItem> topRatedShops,
    required List<ShopItem> allShops,
  }) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        final metrics = notification.metrics;
        if (metrics.axis == Axis.vertical &&
            metrics.extentAfter < 600 &&
            _lastResult?.nextCursor != null &&
            _lastResult!.vendors.length >= _limit &&
            _limit < kDiscoveryPageLimit) {
          setState(() => _limit += _pageSize);
        }
        return false;
      },
      child: RefreshIndicator(
        color: AppColors.homeNavActive,
        onRefresh: _refreshShops,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(child: VGapPx(18)),
            if (sponsored.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: ShopsSectionHeader(title: 'Sponsored Shops'),
              ),
              SliverToBoxAdapter(child: VGapPx(12)),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: SponsoredShopCard.listHeight(r),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                    itemCount: sponsored.length,
                    separatorBuilder: (_, _) => HGapPx(12),
                    itemBuilder: (context, index) {
                      final shop = sponsored[index];
                      return _TrackedSponsoredShopCard(shop: shop);
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(child: VGapPx(20)),
            ],
            if (topRatedShops.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: ShopsSectionHeader(
                  title: 'Top Rated Near You',
                  icon: LucideIcons.star,
                  iconColor: AppColors.brandOrange,
                ),
              ),
              SliverToBoxAdapter(child: VGapPx(12)),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: TopRatedShopCard.listHeight(r),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                    itemCount: topRatedShops.length,
                    separatorBuilder: (_, _) => HGapPx(12),
                    itemBuilder: (context, index) {
                      return TopRatedShopCard(shop: topRatedShops[index]);
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(child: VGapPx(20)),
            ],
            const SliverToBoxAdapter(
              child: ShopsSectionHeader(
                title: 'All Shops Near You',
                showSeeAll: false,
              ),
            ),
            SliverToBoxAdapter(child: VGapPx(12)),
            SliverToBoxAdapter(
              child: ShopsQuickFilterChips(
                selected: _selectedQuickFilters,
                onSelected: _onQuickFilterSelected,
              ),
            ),
            SliverToBoxAdapter(child: VGapPx(12)),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                r.screenPadding.left,
                0,
                r.screenPadding.right,
                r.rh(24),
              ),
              sliver: SliverList.separated(
                itemCount: allShops.length,
                separatorBuilder: (_, _) => VGapPx(10),
                itemBuilder: (context, index) {
                  return ShopListCard(shop: allShops[index]);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final discovery = ref.watch(discoveryResultProvider(_queryParams));
    _lastResult = discovery.asData?.value ?? _lastResult;
    final shown =
        _limit > _pageSize && discovery.isLoading && _lastResult != null
        ? AsyncData(_lastResult!)
        : discovery;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _searchController,
          builder: (context, value, _) {
            final showResults = value.text.trim().isNotEmpty;
            return PopScope(
              canPop: !showResults,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) {
                  _clearSearch();
                }
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(r),
                      VGapPx(12),
                      CompositedTransformTarget(
                        link: _searchLayerLink,
                        child: HomeSearchBar(
                          controller: _searchController,
                          focusNode: _searchFocus,
                          onSubmitted: _submitSearch,
                          onChanged: _onSearchChanged,
                        ),
                      ),
                      VGapPx(12),
                      ShopsFilterChips(
                        selected: _selectedFilter,
                        // Deals is offered only when some shop has one.
                        showDeals:
                            discovery.asData?.value.vendors.any(
                              (v) => v.offer?.trim().isNotEmpty ?? false,
                            ) ??
                            false,
                        onSelected: (value) =>
                            setState(() => _selectedFilter = value),
                      ),
                      if (ref.watch(isPremiumProvider)) ...[
                        VGapPx(10),
                        PremiumRadiusChips(
                          selectedMeters: ref.watch(
                            premiumRadiusMetersProvider,
                          ),
                          onSelected: (meters) => ref
                              .read(premiumRadiusMetersProvider.notifier)
                              .setRadiusMeters(meters),
                        ),
                      ] else if (canBuyPremium)
                        PremiumUpsellPill(
                          label: 'Up to $kFreeShopLimit shops within 1 km',
                          onTap: () => context.push(AppRoutes.profilePremium),
                        ),
                      VGapPx(12),
                      Expanded(
                        child: shown.when(
                          skipLoadingOnReload: true,
                          loading: () => const SkeletonListBody(),
                          error: (error, _) {
                            if (!_didAutoRetry) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted || _didAutoRetry) return;
                                setState(() => _didAutoRetry = true);
                                ref.invalidate(
                                  discoveryResultProvider(_queryParams),
                                );
                              });
                              return const SkeletonListBody();
                            }
                            return _ErrorState(
                              message: error.toString(),
                              onRetry: () {
                                setState(() => _didAutoRetry = false);
                                ref.invalidate(
                                  discoveryResultProvider(_queryParams),
                                );
                              },
                              onBack: () => popOrGoHome(context),
                            );
                          },
                          data: (result) {
                            if (!AppConfig.useApi) {
                              return _buildShopFeed(
                                r: r,
                                sponsored: ShopsMockData.sponsoredShops,
                                topRatedShops: ShopsMockData.topRatedShops,
                                allShops: ShopsMockData.allShops,
                              );
                            }

                            final favoriteIds = {
                              for (final shop in ref.watch(
                                profileProvider.select(
                                  (state) => state.favorites,
                                ),
                              ))
                                shop.vendorId,
                            };
                            var vendors = [...result.vendors];
                            if (_selectedFilter == ShopsFilterType.favorites) {
                              vendors = vendors
                                  .where(
                                    (vendor) =>
                                        vendor.isFavorite ||
                                        favoriteIds.contains(vendor.id),
                                  )
                                  .toList();
                            } else if (_selectedFilter ==
                                ShopsFilterType.deals) {
                              vendors = vendors
                                  .where(
                                    (vendor) =>
                                        vendor.offer != null &&
                                        vendor.offer!.trim().isNotEmpty,
                                  )
                                  .toList();
                            }

                            final sponsored = result.sponsored
                                .map(VendorUiMapper.toShopItem)
                                .toList();
                            final categorySlug = widget.initialCategorySlug;
                            if (AppConfig.useApi &&
                                categorySlug != null &&
                                categorySlug.isNotEmpty) {
                              final coords = ref.watch(
                                currentCoordinatesProvider,
                              );
                              final categoryAds = ref.watch(
                                categoryAdPlacementsProvider((
                                  lat: coords.latitude,
                                  lng: coords.longitude,
                                  categoryId: null,
                                  category: categorySlug,
                                )),
                              );
                              final boosted = categoryAds.maybeWhen(
                                data: (placements) => placements
                                    .map(AdUiMapper.toShopItem)
                                    .toList(),
                                orElse: () => const <ShopItem>[],
                              );
                              if (boosted.isNotEmpty) {
                                final boostedIds = boosted
                                    .map((shop) => shop.id)
                                    .toSet();
                                sponsored
                                  ..removeWhere(
                                    (shop) => boostedIds.contains(shop.id),
                                  )
                                  ..insertAll(0, boosted);
                              }
                            }
                            final topRated = [...vendors]
                              ..sort((a, b) => b.rating.compareTo(a.rating));
                            final topRatedShops = topRated
                                .take(6)
                                .map(VendorUiMapper.toShopItem)
                                .toList();
                            final allShops = vendors
                                .map(VendorUiMapper.toShopItem)
                                .toList();

                            if (sponsored.isEmpty &&
                                topRatedShops.isEmpty &&
                                allShops.isEmpty) {
                              return RefreshIndicator(
                                color: AppColors.homeNavActive,
                                onRefresh: _refreshShops,
                                child: CustomScrollView(
                                  physics: const AlwaysScrollableScrollPhysics(
                                    parent: BouncingScrollPhysics(),
                                  ),
                                  slivers: [
                                    SliverFillRemaining(
                                      hasScrollBody: false,
                                      child: _EmptyState(
                                        lateNight: _lateNightSelected,
                                        onRetry: _refreshShops,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            return _buildShopFeed(
                              r: r,
                              sponsored: sponsored,
                              topRatedShops: topRatedShops,
                              allShops: allShops,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  if (showResults)
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _clearSearch,
                      ),
                    ),
                  HomeSearchOverlay(
                    layerLink: _searchLayerLink,
                    controller: _searchController,
                    onClose: _clearSearch,
                    onResultTap: _onSearchResultTap,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onRetry, this.lateNight = false});

  final VoidCallback onRetry;
  final bool lateNight;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(r.rw(24)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              lateNight ? LucideIcons.moonStar : LucideIcons.store,
              size: r.sp(40),
              color: AppColors.textMuted,
            ),
            VGapPx(12),
            Text(
              lateNight
                  ? 'No late-night shops nearby yet'
                  : 'No shops found nearby',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(15),
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            VGapPx(4),
            Text(
              lateNight
                  ? 'Shops that stay open late will show up here.'
                  : 'Try widening your search or check your connection.',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                color: AppColors.textMuted,
              ),
            ),
            VGapPx(16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
    this.onBack,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
            if (onBack != null) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: onBack, child: const Text('Go back')),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrackedSponsoredShopCard extends ConsumerStatefulWidget {
  const _TrackedSponsoredShopCard({required this.shop});

  final ShopItem shop;

  @override
  ConsumerState<_TrackedSponsoredShopCard> createState() =>
      _TrackedSponsoredShopCardState();
}

class _TrackedSponsoredShopCardState
    extends ConsumerState<_TrackedSponsoredShopCard> {
  @override
  void initState() {
    super.initState();
    final adId = widget.shop.adId;
    if (adId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(adTrackingProvider).trackImpression(adId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SponsoredShopCard(
      shop: widget.shop,
      onTap: () {
        final adId = widget.shop.adId;
        if (adId != null) {
          ref.read(adTrackingProvider).trackClick(adId);
        }
        openShopDetail(context, widget.shop.id);
      },
    );
  }
}
