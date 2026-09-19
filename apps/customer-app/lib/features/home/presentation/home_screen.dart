import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../../core/location/location_provider.dart';
import '../../ads/application/ad_provider.dart';
import '../../ads/domain/ad_placement.dart';
import '../../auth/data/device_registration.dart';
import '../../profile/application/profile_provider.dart';
import '../../products/presentation/product_navigation.dart';
import '../../search/application/search_provider.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/application/discovery_radius.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../../home/data/home_feed_models.dart';
import '../../home/data/home_mock_data.dart';
import '../../search/data/search_models.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../visual_search/presentation/visual_search_camera_modal.dart';
import 'location_picker_sheet.dart';
import 'widgets/home_category_row.dart';
import 'widgets/home_explore_header.dart';
import 'widgets/home_feed_section.dart';
import 'widgets/home_header.dart';
import 'widgets/home_promo_cards.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/home_search_results_window.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocus;
  final LayerLink _searchLayerLink = LayerLink();

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocus = FocusNode();
    Future.microtask(() => ref.read(geoLocationProvider.future));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _promptForLocationIfNeeded();
      unawaited(registerDeviceIfSignedIn(ref));
    });
  }

  Future<void> _promptForLocationIfNeeded() async {
    if (!mounted) return;
    if (ref.read(onboardingProvider).hasUserChosenLocation) {
      return;
    }
    await showLocationPickerSheet(context);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  String get _liveQuery => _searchController.text.trim();

  bool get _showResults => _liveQuery.isNotEmpty;

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onSearchChanged(String value) {
    setState(() {});
    ref.read(homeDebouncedSearchQueryProvider.notifier).setQuery(value);
  }

  Future<void> _submit(String query) {
    final trimmed = query.trim();
    _searchController
      ..text = trimmed
      ..selection = TextSelection.collapsed(offset: trimmed.length);
    setState(() {});
    ref
        .read(homeDebouncedSearchQueryProvider.notifier)
        .setQueryImmediate(trimmed);
    if (trimmed.isEmpty) {
      return Future.value();
    }
    _searchFocus.unfocus();
    return ref.read(searchProvider.notifier).rememberRecent(trimmed);
  }

  void _clearQuery() {
    _searchController.clear();
    _searchFocus.unfocus();
    ref.read(homeDebouncedSearchQueryProvider.notifier).clear();
    setState(() {});
  }

  Future<void> _refreshNearbyShops() {
    ref.invalidate(homeAdPlacementsProvider);
    return refreshDiscovery(ref);
  }

  void _onAdTap(AdPlacement placement) {
    ref.read(adTrackingProvider).trackClick(placement.id);
    if (placement.isProduct && placement.productId != null) {
      openProductDetail(context, placement.productId!);
      return;
    }
    openShopDetail(context, placement.vendorId);
  }

  void _onResultTap(SearchResultItem item) {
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

  @override
  Widget build(BuildContext context) {
    final onboarding = ref.watch(onboardingProvider);
    final city = onboarding.city;
    final isPremium = ref.watch(profileProvider).isPremium;
    final homeParams = homeDiscoveryParams.copyWith(
      radiusMeters: clientDiscoveryRadius(
        isPremium: isPremium,
        premiumRadiusMeters: ref.watch(premiumRadiusMetersProvider),
      ),
    );
    final discovery = ref.watch(discoveryResultProvider(homeParams));
    final debouncedQuery = ref.watch(homeDebouncedSearchQueryProvider);
    final awaitingDebounce =
        _showResults && debouncedQuery != _liveQuery && _liveQuery.isNotEmpty;
    final searchResults = (!_showResults || debouncedQuery.isEmpty)
        ? null
        : ref.watch(searchResultsProvider(debouncedQuery));
    final categories = [
      HomeCategoryItem(
        icon: LucideIcons.store,
        label: 'Shop',
        iconColor: AppColors.categoryShop,
        iconBgColor: AppColors.categoryShopBg,
        imageAsset: HomeCategoryAssets.shop,
        onTap: () => context.push(AppRoutes.shopsNearYou),
      ),
      HomeCategoryItem(
        icon: LucideIcons.wrench,
        label: 'Services',
        iconColor: AppColors.categoryServices,
        iconBgColor: AppColors.categoryServicesBg,
        imageAsset: HomeCategoryAssets.services,
        onTap: () => context.push(AppRoutes.urbanServices),
      ),
      HomeCategoryItem(
        icon: LucideIcons.briefcase,
        label: 'Jobs',
        iconColor: AppColors.categoryJobs,
        iconBgColor: AppColors.categoryJobsBg,
        imageAsset: HomeCategoryAssets.jobs,
        onTap: () => context.push(AppRoutes.jobsNearYou),
      ),
      HomeCategoryItem(
        icon: LucideIcons.utensils,
        label: 'Food',
        iconColor: AppColors.categoryFood,
        iconBgColor: AppColors.categoryFoodBg,
        imageAsset: HomeCategoryAssets.food,
        onTap: () => context.push(
          '${AppRoutes.shopsNearYou}?category=restaurant-food',
        ),
      ),
      HomeCategoryItem(
        icon: LucideIcons.ticket,
        label: 'Fun',
        iconColor: AppColors.categoryFun,
        iconBgColor: AppColors.categoryFunBg,
        imageAsset: HomeCategoryAssets.fun,
        onTap: () => context.push(AppRoutes.localEvents),
      ),
      HomeCategoryItem(
        icon: LucideIcons.building2,
        label: 'Stay',
        iconColor: AppColors.categoryStay,
        iconBgColor: AppColors.categoryStayBg,
        imageAsset: HomeCategoryAssets.stay,
        onTap: () => context.push(
          '${AppRoutes.shopsNearYou}?category=hotels-stays',
        ),
      ),
      HomeCategoryItem(
        icon: LucideIcons.layoutGrid,
        label: 'More',
        iconColor: AppColors.textSecondary,
        iconBgColor: AppColors.background,
        imageAsset: HomeCategoryAssets.more,
        onTap: () => context.go(AppRoutes.categories),
      ),
    ];

    final r = context.r;
    final sellers = discovery.maybeWhen(
      data: (result) {
        if (result.vendors.isEmpty) {
          return AppConfig.useApi ? const <HomeSellerItem>[] : HomeMockData.topSellers;
        }
        return result.vendors
            .take(6)
            .map(VendorUiMapper.toHomeSeller)
            .toList();
      },
      orElse: () =>
          AppConfig.useApi ? const <HomeSellerItem>[] : HomeMockData.topSellers,
    );
    final coordinates = ref.watch(currentCoordinatesProvider);
    final locationReady = onboarding.hasUserChosenLocation ||
        ref.watch(geoLocationProvider).hasValue;
    final homeAds = locationReady
        ? ref.watch(
            homeAdPlacementsProvider((
              lat: coordinates.latitude,
              lng: coordinates.longitude,
              categoryId: null,
            )),
          )
        : const AsyncValue<List<AdPlacement>>.loading();
    final sponsoredBanners = homeAds.maybeWhen(
      data: (placements) {
        if (placements.isEmpty) {
          return AppConfig.useApi
              ? const <HomeSponsoredBannerData>[]
              : HomeMockData.sponsoredBanners;
        }
        return placements
            .take(3)
            .map(
              (placement) => HomeSponsoredBannerData(
                adId: placement.id,
                vendorId: placement.vendorId,
                productId: placement.productId,
                imageUrl: placement.imageUrl,
                badgeLabel: placement.label,
                headline: placement.title,
                subtitle: placement.vendorLocality ?? placement.vendorName,
                ctaLabel: 'Shop now',
                onTap: () => _onAdTap(placement),
              ),
            )
            .toList();
      },
      orElse: () => AppConfig.useApi
          ? const <HomeSponsoredBannerData>[]
          : HomeMockData.sponsoredBanners,
    );

    return Container(
      color: AppColors.homeBg,
      child: SafeArea(
        bottom: false,
        child: PopScope(
          canPop: !_showResults,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              _clearQuery();
            }
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              RefreshIndicator(
                color: AppColors.homeNavActive,
                onRefresh: _refreshNearbyShops,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                  SliverToBoxAdapter(
                    child: HomeTopBar(
                      onLocationTap: () => showLocationPickerSheet(context),
                    ),
                  ),
                  PinnedHeaderSliver(
                    child: ColoredBox(
                      color: AppColors.homeBg,
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: r.rh(12),
                          bottom: r.rh(12),
                        ),
                        child: CompositedTransformTarget(
                          link: _searchLayerLink,
                          child: HomeSearchBar(
                            controller: _searchController,
                            focusNode: _searchFocus,
                            onSubmitted: _submit,
                            onChanged: _onSearchChanged,
                            onCameraTap: () =>
                                VisualSearchCameraModal.show(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: HomeExploreHeaderDelegate(
                      items: categories,
                      maxExtent: HomeExploreHeaderDelegate.maxExtentFor(
                        context,
                      ),
                      minExtent: HomeCategoryStrip.heightFor(context),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        VGapPx(18),
                        HomePromoCards(
                          onNearYouTap: () =>
                              context.push(AppRoutes.shopsNearYou),
                          onGoBeyondTap: () =>
                              context.push(AppRoutes.profilePremium),
                          nearYouCountLoading:
                              discovery.isLoading && !discovery.hasValue,
                          nearYouStoreCount: discovery.maybeWhen(
                            skipLoadingOnReload: true,
                            data: (result) => result.vendors.length,
                            orElse: () => null,
                          ),
                        ),
                        VGapPx(18),
                        HomeFeedSection(
                          city: city,
                          sponsoredBanners: sponsoredBanners,
                          sponsoredBannersLoading: homeAds.isLoading,
                          sellers: sellers,
                          sellersLoading:
                              discovery.isLoading && !discovery.hasValue,
                          productsLoading: discovery.when(
                            skipLoadingOnReload: true,
                            data: (result) {
                              if (result.vendors.isEmpty) {
                                return false;
                              }
                              return ref
                                  .watch(
                                    vendorProductsProvider(
                                      result.vendors.first.id,
                                    ),
                                  )
                                  .isLoading;
                            },
                            error: (_, __) => false,
                            loading: () => true,
                          ),
                          products: discovery.maybeWhen(
                            data: (result) {
                              if (result.vendors.isEmpty) {
                                return AppConfig.useApi
                                    ? const <HomeProductItem>[]
                                    : HomeMockData.topProducts;
                              }
                              final vendor = result.vendors.first;
                              return ref
                                  .watch(vendorProductsProvider(vendor.id))
                                  .maybeWhen(
                                    data: (products) {
                                      if (products.isEmpty) {
                                        return AppConfig.useApi
                                            ? const <HomeProductItem>[]
                                            : HomeMockData.topProducts;
                                      }
                                      return products
                                          .take(4)
                                          .map(VendorUiMapper.toHomeProduct)
                                          .toList();
                                    },
                                    orElse: () => AppConfig.useApi
                                        ? const <HomeProductItem>[]
                                        : HomeMockData.topProducts,
                                  );
                            },
                            orElse: () => AppConfig.useApi
                                ? const <HomeProductItem>[]
                                : HomeMockData.topProducts,
                          ),
                          onSellersSeeAll: () =>
                              context.push(AppRoutes.shopsNearYou),
                          onProductsSeeAll: () => _searchFocus.requestFocus(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              ),
              if (_showResults)
                CompositedTransformFollower(
                  link: _searchLayerLink,
                  showWhenUnlinked: false,
                  targetAnchor: Alignment.bottomCenter,
                  followerAnchor: Alignment.topCenter,
                  offset: Offset(0, r.rh(8)),
                  child: SizedBox(
                    width: MediaQuery.sizeOf(context).width,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.homePadding.left,
                      ),
                      child: HomeSearchResultsWindow(
                        query: _liveQuery,
                        results: searchResults?.maybeWhen(
                              data: (result) => mergeSearchShopResults(
                                products: result.products
                                    .map(
                                      VendorUiMapper.toSearchResultFromProduct,
                                    )
                                    .toList(),
                                vendors: result.vendors
                                    .map(
                                      VendorUiMapper.toSearchResultFromVendor,
                                    )
                                    .toList(),
                                capUniqueShops: !isPremium,
                              ),
                              orElse: () => const <SearchResultItem>[],
                            ) ??
                            const <SearchResultItem>[],
                        isLoading: searchResults == null
                            ? awaitingDebounce
                            : searchResults.isLoading &&
                                !searchResults.hasValue,
                        errorMessage: searchResults?.hasError == true
                            ? searchResults!.error.toString()
                            : null,
                        showPremiumUpsell: !isPremium &&
                            (searchResults?.maybeWhen(
                                  data: (result) => result.hasMoreShops,
                                  orElse: () => false,
                                ) ??
                                false),
                        onUnlockPremium: () =>
                            context.push(AppRoutes.profilePremium),
                        onClose: _clearQuery,
                        onResultTap: _onResultTap,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
