import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../ads/application/ad_provider.dart';
import '../../ads/domain/ad_placement.dart';
import '../../auth/data/device_registration.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../products/presentation/product_navigation.dart';
import '../../search/application/search_provider.dart';
import '../../search/data/search_models.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../visual_search/presentation/visual_search_camera_modal.dart';
import '../application/home_scroll_peek_provider.dart';
import 'widgets/home_banner_source.dart';
import 'widgets/home_bottom_nav.dart';
import '../../shell/presentation/main_tab_scope.dart';
import 'location_picker_sheet.dart';
import 'widgets/home_category_items.dart';
import 'widgets/home_category_row.dart';
import 'widgets/home_discovery_feed.dart';
import 'widgets/home_folder_tabs.dart';
import 'widgets/home_header.dart';
import 'widgets/home_hero.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/home_search_overlay.dart';
import 'widgets/home_sponsored_banner.dart';
import 'widgets/home_tab_body.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocus;
  late final ScrollController _scrollController;
  final LayerLink _searchLayerLink = LayerLink();
  HomeTab _tab = HomeTab.nearbyDeals;
  final _slideColor = ValueNotifier<Color>(AppColors.navy);
  final _plainColor = ValueNotifier<Color>(AppColors.navy);

  bool get _onDeals => _tab == HomeTab.nearbyDeals;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocus = FocusNode();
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
    _searchFocus.dispose();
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

  void _onSearchChanged(String value) {
    ref.read(homeDebouncedSearchQueryProvider.notifier).setQuery(value);
  }

  Future<void> _submit(String query) {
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

  void _clearQuery() {
    _searchController.clear();
    _searchFocus.unfocus();
    ref.read(homeDebouncedSearchQueryProvider.notifier).clear();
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
    final r = context.r;
    final categories = homeCategoryItems(context);

    return MainTabScope(
      tab: HomeNavItem.home,
      keepChildWhenInactive: true,
      child: Container(
        color: AppColors.homeBg,
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _searchController,
          builder: (context, value, _) {
            final showResults = value.text.trim().isNotEmpty;
            return PopScope(
              canPop: !showResults && _onDeals,
              onPopInvokedWithResult: (didPop, _) {
                if (didPop) return;
                if (showResults) {
                  _clearQuery();
                } else {
                  setState(() => _tab = HomeTab.nearbyDeals);
                }
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  RefreshIndicator(
                    color: AppColors.homeNavActive,
                    edgeOffset: MediaQuery.paddingOf(context).top,
                    onRefresh: _refreshNearbyShops,
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: _hero(context),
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
                                HomeDiscoveryFeed(onBrandTap: _submit),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (showResults)
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _clearQuery,
                      ),
                    ),
                  HomeSearchOverlay(
                    layerLink: _searchLayerLink,
                    controller: _searchController,
                    onClose: _clearQuery,
                    onResultTap: _onResultTap,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  HomeHeroDelegate _hero(BuildContext context) => HomeHeroDelegate.of(
    context,
    showBanner: _onDeals,
    bannerBuilder: (headerInset, contentHeight) => Stack(
      children: [
        Offstage(
          offstage: !_onDeals,
          child: Consumer(
            builder: (context, ref, _) {
              final ads = watchHomeBanners(ref, onAdTap: _onAdTap);
              return HomeSponsoredBanner(
                banners: ads.banners,
                isLoading: ads.isLoading,
                headerInset: headerInset,
                // The slides keep their size while hidden on other tabs.
                contentHeight: math.max(contentHeight, context.r.rw(160)),
                active: _onDeals,
                color: _slideColor,
                // Darken down to the bottom of the tabs only.
                scrimHeight:
                    headerInset -
                    context.r.rw(16) -
                    HomeSearchBar.heightFor(context),
              );
            },
          ),
        ),
        if (!_onDeals) ...[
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
      heroColor: _onDeals ? _slideColor : _plainColor,
      tabs: homeFolderTabs(context, (tab) => setState(() => _tab = tab)),
      selectedIndex: _tab.index,
      child: searchSlot,
    ),
    search: CompositedTransformTarget(
      link: _searchLayerLink,
      child: HomeSearchBar(
        controller: _searchController,
        focusNode: _searchFocus,
        onSubmitted: _submit,
        onChanged: _onSearchChanged,
        onCameraTap: () => VisualSearchCameraModal.show(context),
      ),
    ),
  );
}
