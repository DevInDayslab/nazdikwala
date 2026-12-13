import 'dart:async';
import 'dart:math' as math;

import '../../marketplace/data/marketplace_repository.dart';
import '../../marketplace/presentation/sell_fab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../ads/application/ad_provider.dart';
import '../../ads/domain/ad_placement.dart';
import '../../auth/data/device_registration.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../products/presentation/product_navigation.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../application/home_scroll_peek_provider.dart';
import '../application/home_promos_provider.dart';
import 'widgets/home_banner_source.dart';
import 'widgets/home_bottom_nav.dart';
import '../../shell/presentation/main_tab_scope.dart';
import 'location_picker_sheet.dart';
import 'widgets/home_category_items.dart';
import 'widgets/home_category_row.dart';
import 'widgets/home_discovery_feed.dart';
import 'widgets/home_folder_tabs.dart';
import 'widgets/home_header.dart';
import '../data/home_feed_models.dart';
import 'widgets/home_hero.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/home_sponsored_banner.dart';
import 'widgets/home_tab_body.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  final _listingSearchController = TextEditingController();
  HomeTab _tab = HomeTab.nearbyDeals;
  final _slideColor = ValueNotifier<Color>(AppColors.navy);
  final _plainColor = ValueNotifier<Color>(AppColors.navy);

  bool get _onDeals => _tab == HomeTab.nearbyDeals;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_onHomeScroll);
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
    _scrollController.removeListener(_onHomeScroll);
    _scrollController.dispose();
    _searchController.dispose();
    _listingSearchController.dispose();
    _slideColor.dispose();
    _plainColor.dispose();
    super.dispose();
  }

  void _onHomeScroll() {
    if (!_scrollController.hasClients) return;
    ref
        .read(homeScrollCartPeekProvider.notifier)
        .onScroll(_scrollController.offset);
  }

  /// Search opens on its own page; the bar here stays empty.
  void _openSearch([String query = '']) {
    _searchController.clear();
    context.push(AppRoutes.searchResultsPath(query));
  }

  Future<void> _refreshNearbyShops() {
    ref.invalidate(homeAdPlacementsProvider);
    ref.invalidate(homePromosProvider);
    ref.invalidate(listingFeedProvider);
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

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final categories = homeCategoryItems(context);

    return MainTabScope(
      tab: HomeNavItem.home,
      keepChildWhenInactive: true,
      child: Container(
        color: AppColors.homeBg,
        child: PopScope(
          canPop: _onDeals,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(() => _tab = HomeTab.nearbyDeals);
          },
          child: Stack(
            children: [
              RefreshIndicator(
                color: AppColors.homeNavActive,
                edgeOffset: MediaQuery.paddingOf(context).top,
                onRefresh: _refreshNearbyShops,
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: ClampingScrollPhysics(),
                  ),
                  slivers: [
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _hero(
                        context,
                        watchHomeBanners(ref, onAdTap: _onAdTap),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: HomeTabBody(
                        tab: _tab,
                        deals: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(top: r.rh(8)),
                              child: HomeCategoryRow(
                                items: categories,
                                selectedIndex: 0,
                              ),
                            ),
                            HomeDiscoveryFeed(onBrandTap: _openSearch),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_tab == HomeTab.buySell)
                Positioned(
                  right: r.rw(16),
                  bottom: MediaQuery.paddingOf(context).bottom + r.rw(16),
                  child: const SellFab(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  HomeHeroDelegate _hero(
    BuildContext context,
    ({List<HomeSponsoredBannerData> banners, bool isLoading}) ads,
  ) {
    // With no paid ads the carousel shows Gloxal's own promos, so it stays open.
    final showHero = _onDeals;
    return HomeHeroDelegate.of(
      context,
      showBanner: showHero,
      bannerBuilder: (headerInset, contentHeight) => Stack(
        children: [
          Offstage(
            offstage: !showHero,
            child: Builder(
              builder: (context) => HomeSponsoredBanner(
                banners: ads.banners,
                promos: ref.watch(homePromosProvider).value ?? const [],
                isLoading: ads.isLoading,
                headerInset: headerInset,
                // The slides keep their size while hidden on other tabs.
                contentHeight: math.max(contentHeight, context.r.rw(160)),
                active: showHero,
                color: _slideColor,
                // Darken down to the bottom of the tabs only.
                scrimHeight:
                    headerInset -
                    context.r.rw(16) -
                    HomeSearchBar.heightFor(context),
              ),
            ),
          ),
          if (!showHero) ...[
            Container(height: headerInset, color: AppColors.navy),
            Builder(
              builder: (context) => Container(
                height:
                    headerInset -
                    context.r.rw(16) -
                    HomeSearchBar.heightFor(context),
                color: Colors.black.withValues(alpha: 0.4),
              ),
            ),
          ],
        ],
      ),
      header: HomeTopBar(
        onHero: true,
        onLocationTap: () => showLocationPickerSheet(context),
      ),
      tabsBuilder: (searchSlot) => HomeFolderTabsPanel(
        onHero: true,
        heroColor: showHero ? _slideColor : _plainColor,
        tabs: homeFolderTabs(context, (tab) => setState(() => _tab = tab)),
        selectedIndex: _tab.index,
        child: searchSlot,
      ),
      search: _tab == HomeTab.buySell
          ? HomeSearchBar(
              key: const ValueKey('listing-search'),
              controller: _listingSearchController,
              hint: 'Search Buy & Sell',
              showCamera: false,
              onChanged: ref.read(listingFilterProvider.notifier).search,
              onSubmitted: ref.read(listingFilterProvider.notifier).search,
            )
          : HomeSearchBar(
              controller: _searchController,
              onTap: _openSearch,
              onSubmitted: _openSearch,
            ),
    );
  }
}
