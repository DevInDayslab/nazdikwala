import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/platform_features.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_responsive.dart';
import '../../ads/application/ad_provider.dart';
import '../../ads/data/ad_ui_mapper.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/application/discovery_radius.dart';
import '../../discovery/data/discovery_models.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../../discovery/presentation/premium_radius_chips.dart';
import '../../home/presentation/widgets/home_bottom_nav.dart';
import '../../home/presentation/widgets/home_folder_tabs.dart';
import '../../home/presentation/widgets/home_search_bar.dart';
import '../../shell/presentation/main_tab_scope.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../profile/application/profile_provider.dart';
import '../../products/presentation/product_navigation.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../posts/data/explore_post.dart';
import '../../stories/data/stories.dart';
import '../../posts/data/local_posts.dart';
import '../../posts/presentation/follow_shop.dart';
import '../application/search_provider.dart';
import '../application/explore_products_provider.dart';
import 'widgets/search_discovery_pane.dart';
import '../data/search_mock_data.dart';
import '../data/search_models.dart';
import '../../cart/application/cart_provider.dart';
import '../../cart/presentation/cart_navigation.dart';
import '../../home/presentation/widgets/home_feed_sections.dart';
import '../../products/presentation/widgets/product_tile.dart';
import 'widgets/explore_feed_widgets.dart';
import 'widgets/explore_grid.dart';
import 'widgets/explore_post_feed.dart';
import 'widgets/search_premium_card.dart';
import 'widgets/explore_header.dart';
import 'widgets/search_body.dart';
import '../../stories/presentation/story_widgets.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen>
    with TickerProviderStateMixin {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  ExploreChipId _selectedChip = ExploreChipId.all;
  bool _following = false;
  bool _didPrimeGeo = false;
  final _scroll = ScrollController();

  /// Optimistic favourite state while a toggle is in flight or just done.
  final Map<String, bool> _favoriteOverrides = {};

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  SearchNotifier get _search => ref.read(searchProvider.notifier);

  void _onQueryChanged(String value) {
    ref.read(exploreDebouncedSearchQueryProvider.notifier).setQuery(value);
    if (value.trim().isEmpty) {
      _search.clearQuery();
    }
  }

  Future<void> _submit(String query) {
    final trimmed = query.trim();
    _controller
      ..text = trimmed
      ..selection = TextSelection.collapsed(offset: trimmed.length);
    ref
        .read(exploreDebouncedSearchQueryProvider.notifier)
        .setQueryImmediate(trimmed);
    if (trimmed.isEmpty) {
      return _search.clearQuery();
    }
    _focusNode.unfocus();
    return _search.submit(trimmed);
  }

  void _onPopularSelected(SearchPopularCategory category) {
    final route = category.route;
    if (route != null) {
      context.go(route);
      return;
    }
    final query = category.query;
    if (query != null && query.isNotEmpty) {
      _submit(query);
    }
  }

  void _onExploreTileTap(ExploreTile tile) {
    final productId = tile.productId;
    if (productId != null && productId.isNotEmpty) {
      openProductDetail(context, productId);
      return;
    }
    final shopId = tile.shopId;
    if (shopId != null && shopId.isNotEmpty) {
      openShopDetail(context, shopId);
    }
  }

  void _onResultTap(SearchResultItem item) {
    _focusNode.unfocus();
    if (item.adId != null) {
      ref.read(adTrackingProvider).trackClick(item.adId!);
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

  DiscoveryQueryParams _exploreParamsFor(ExploreChipId chip) {
    final isPremium = ref.watch(isPremiumProvider);
    return exploreDiscoveryParams.copyWith(
      radiusMeters: clientDiscoveryRadius(
        isPremium: isPremium,
        premiumRadiusMeters: ref.watch(premiumRadiusMetersProvider),
      ),
      vendorKind: _chipVendorKind(chip),
      category: chip == ExploreChipId.food ? 'restaurant-food' : null,
    );
  }

  List<ExploreTile> _tilesFromDiscovery(
    DiscoveryResult result,
    ExploreChipId chip,
    List<SearchProductHit> hits,
  ) {
    final vendorTiles = result.vendors
        .map(VendorUiMapper.toExploreTileFromVendor)
        .toList();
    final withProducts = switch (chip) {
      ExploreChipId.all || ExploreChipId.products || ExploreChipId.food => true,
      ExploreChipId.shops || ExploreChipId.services => false,
    };
    if (!withProducts) return vendorTiles;

    return [
      ...[
        ...result.products,
        ...hits,
      ].map(VendorUiMapper.toExploreTileFromProduct),
      ...vendorTiles,
    ];
  }

  List<ExploreTile> _previewTiles(
    AsyncValue<DiscoveryResult> result,
    ExploreChipId chip,
  ) {
    if (!AppConfig.useApi) return SearchMockData.exploreTilesFor(chip);
    return result.asData?.value.vendors
            .map(VendorUiMapper.toExploreTileFromVendor)
            .toList() ??
        const [];
  }

  /// A product on the feed, added to the cart the same way Home does it.
  Widget _productTile(
    ExploreTile tile,
    double width,
    List<SearchProductHit> hits,
  ) {
    SearchProductHit? match;
    for (final hit in hits) {
      if (hit.product.id == tile.productId) {
        match = hit;
        break;
      }
    }
    return Consumer(
      builder: (context, ref, _) {
        final hit = match;
        if (hit == null) {
          return exploreProductTile(
            context,
            tile,
            width,
            onTap: () => _onExploreTileTap(tile),
          );
        }
        final item = VendorUiMapper.toHomeProduct(hit.product);
        final shopId = hit.vendor.id;
        final lineKey = '$shopId::${item.id}';
        final quantity = ref.watch(
          cartProvider.select(
            (cart) => cart.quantityFor(sellerId: shopId, productId: item.id),
          ),
        );
        return ProductTile(
          tileWidth: width,
          name: tile.title,
          price: item.salePrice,
          originalPrice: tile.originalPrice == null ? null : item.originalPrice,
          offer: tile.offer,
          rating: tile.rating ?? 0,
          imageColor: tile.imageColor,
          placeholderIcon: tile.placeholderIcon,
          imageUrl: tile.imageUrl,
          onTap: () => _onExploreTileTap(tile),
          imageBadge: tile.isSponsored ? const ExploreAdBadge() : null,
          quantity: quantity,
          onAdd: () => addProductToCart(
            context,
            ref,
            productDetailForHomeCart(
              item,
              shopForHomeProduct(item, hit.vendor),
            ),
          ),
          onIncrement: () =>
              ref.read(cartProvider.notifier).incrementQuantity(lineKey),
          onDecrement: () =>
              ref.read(cartProvider.notifier).decrementQuantity(lineKey),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Explore tapped again while open: back to the top.
    ref.listen(exploreScrollToTopProvider, (_, _) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    });
    return MainTabScope(
      tab: HomeNavItem.search,
      placeholder: const ColoredBox(color: AppColors.homeBg),
      child: _buildActiveTab(context),
    );
  }

  Widget _buildActiveTab(BuildContext context) {
    if (!_didPrimeGeo) {
      _didPrimeGeo = true;
      Future.microtask(() => ref.read(geoLocationProvider.future));
    }
    final isPremium = ref.watch(isPremiumProvider);

    // A query spoken on another tab, searched as soon as this one shows.
    if (ref.watch(pendingSearchQueryProvider) != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final query = ref.read(pendingSearchQueryProvider.notifier).take();
        if (query != null) _submit(query);
      });
    }

    final searchBar = HomeSearchBar(
      controller: _controller,
      focusNode: _focusNode,
      hint: _searchHint(_selectedChip),
      onSubmitted: _submit,
      onChanged: _onQueryChanged,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      // Carries the header colour up behind the status bar.
      child: ColoredBox(
        color: AppColors.headerTop,
        child: SafeArea(
          bottom: false,
          child: ColoredBox(
            color: AppColors.homeBg,
            child: NestedScrollView(
              controller: _scroll,
              physics: const BouncingScrollPhysics(),
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                SliverPersistentHeader(
                  // Scrolls away with the feed and returns on a pull down.
                  floating: true,
                  delegate: ExploreHeaderDelegate(
                    tabs: _exploreFolderTabs(),
                    selectedIndex: ExploreChipId.values.indexOf(_selectedChip),
                    searchBar: searchBar,
                    extent: ExploreHeaderDelegate.extentFor(context),
                  ),
                ),
                SliverToBoxAdapter(
                  child: ListenableBuilder(
                    listenable: Listenable.merge([_controller, _focusNode]),
                    builder: (context, _) =>
                        _controller.text.trim().isEmpty && !_focusNode.hasFocus
                        ? ExploreStoriesHeader(
                            following: _following,
                            onChanged: (value) =>
                                setState(() => _following = value),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
                if (isPremium)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: context.r.rh(10)),
                      child: PremiumRadiusChips(
                        selectedMeters: ref.watch(premiumRadiusMetersProvider),
                        onSelected: (meters) => ref
                            .read(premiumRadiusMetersProvider.notifier)
                            .setRadiusMeters(meters),
                      ),
                    ),
                  ),
              ],
              body: ListenableBuilder(
                listenable: Listenable.merge([_controller, _focusNode]),
                builder: (context, _) => _buildSearchBody(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBody(BuildContext context) {
    final liveQuery = _controller.text.trim();
    final hasLiveQuery = liveQuery.isNotEmpty;
    final debouncedQuery = ref.watch(exploreDebouncedSearchQueryProvider);
    final awaitingDebounce = hasLiveQuery && debouncedQuery != liveQuery;
    final apiResults = (!hasLiveQuery || debouncedQuery.isEmpty)
        ? null
        : ref.watch(searchTabResultsProvider(debouncedQuery));
    final exploreParams = _exploreParamsFor(_selectedChip);
    final discovery = ref.watch(discoveryResultProvider(exploreParams));
    final exploring = !hasLiveQuery && !_focusNode.hasFocus;
    final isPremium = ref.watch(isPremiumProvider);

    // Shown only on the idle feed.
    // Products lists the same nearby shops as All, so the two tabs agree.
    final productSource = _selectedChip == ExploreChipId.products
        ? ref.watch(
            discoveryResultProvider(_exploreParamsFor(ExploreChipId.all)),
          )
        : discovery;
    final productHits = exploring
        ? watchExploreProducts(
            ref,
            productSource.asData?.value.vendors ?? const [],
          )
        : const <SearchProductHit>[];
    // The All tab also previews food and services.
    final previewAll = exploring && _selectedChip == ExploreChipId.all;
    List<ExploreTile> preview(ExploreChipId chip) => previewAll
        ? _previewTiles(
            ref.watch(discoveryResultProvider(_exploreParamsFor(chip))),
            chip,
          )
        : const [];

    return Column(
      children: [
        VGapPx(exploring ? 4 : 18),
        Expanded(
          child: hasLiveQuery
              ? _buildSearchResults(
                  awaitingDebounce: awaitingDebounce,
                  apiResults: apiResults,
                  query: liveQuery,
                )
              : _focusNode.hasFocus
              ? SearchDiscoveryPane(
                  params: exploreParams,
                  onQuery: _submit,
                  onCategory: _onPopularSelected,
                  onSeeAllSellers: () {
                    if (isPremium || !canBuyPremium) {
                      context.go(AppRoutes.shopsNearYou);
                      return;
                    }
                    context.push(AppRoutes.profilePremium);
                  },
                )
              : _selectedChip == ExploreChipId.all
              ? ExplorePostFeed(
                  posts: _feedPosts(productHits),
                  isLoading: discovery.isLoading,
                  // Pull to refresh: new stories, new posts, new nearby shops.
                  onRefresh: () async {
                    ref
                      ..invalidate(storiesProvider)
                      ..invalidate(explorePostsProvider);
                    await Future.wait([
                      refreshDiscovery(ref, params: exploreParams),
                      ref.read(explorePostsProvider.future),
                    ]);
                  },
                  onOpenPost: (post) => post.isLocal
                      ? openShopDetail(context, post.shop.id)
                      : context.push('/posts/${post.id}'),
                  onOpenShop: (shop) => openShopDetail(context, shop.id),
                  isFollowing: (shop) => ref
                      .watch(profileProvider)
                      .favorites
                      .any((f) => f.vendorId == shop.id),
                  onFollow: (shop) => toggleFollowShop(context, ref, shop),
                  footer:
                      !isPremium &&
                          discovery.maybeWhen(
                            data: (result) => result.hasMoreShops,
                            orElse: () => false,
                          )
                      ? SearchPremiumCard(
                          onUnlockPremium: () =>
                              context.push(AppRoutes.profilePremium),
                        )
                      : null,
                )
              : ExploreGrid(
                  tiles: discovery.maybeWhen(
                    data: (result) {
                      final tiles = _tilesFromDiscovery(
                        result,
                        _selectedChip,
                        productHits,
                      );
                      if (tiles.isNotEmpty || AppConfig.useApi) {
                        return tiles;
                      }
                      return SearchMockData.exploreTilesFor(_selectedChip);
                    },
                    orElse: () => AppConfig.useApi
                        ? const <ExploreTile>[]
                        : SearchMockData.exploreTilesFor(_selectedChip),
                  ),
                  foodTiles: preview(ExploreChipId.food),
                  serviceTiles: preview(ExploreChipId.services),
                  productBuilder: (context, tile, width) => _productTile(
                    tile,
                    width,
                    [...?discovery.asData?.value.products, ...productHits],
                  ),
                  selectedChip: _selectedChip,
                  showChips: false,
                  isLoading: discovery.isLoading,
                  errorMessage: discovery.hasError
                      ? discovery.error.toString()
                      : null,
                  onRetry: () =>
                      ref.invalidate(discoveryResultProvider(exploreParams)),
                  onRefresh: () => refreshDiscovery(ref, params: exploreParams),
                  onChipSelected: (chip) {
                    setState(() => _selectedChip = chip);
                  },
                  onTileTap: _onExploreTileTap,
                  isFavorite: _isFavorite,
                  onFavoriteTap: _toggleFavorite,
                  showViewMore:
                      !isPremium &&
                      discovery.maybeWhen(
                        data: (result) => result.hasMoreShops,
                        orElse: () => false,
                      ),
                  onViewMore: () => context.push(AppRoutes.profilePremium),
                ),
        ),
      ],
    );
  }

  Widget _buildSearchResults({
    required bool awaitingDebounce,
    required AsyncValue<SearchResult>? apiResults,
    required String query,
  }) {
    if (!AppConfig.useApi) {
      if (awaitingDebounce) {
        return const ExploreSkeletonList();
      }
      return SearchResultsBody(
        query: query,
        results: SearchMockData.resultsFor(query),
        lockedRegion: null,
        onResultTap: _onResultTap,
        onUnlockPremium: () => context.push(AppRoutes.profilePremium),
        showPremiumUpsell: true,
      );
    }

    if (apiResults == null || (apiResults.isLoading && !apiResults.hasValue)) {
      return const ExploreSkeletonList();
    }

    return apiResults.when(
      skipLoadingOnReload: true,
      loading: () => const ExploreSkeletonList(),
      error: (error, _) => SearchErrorBody(
        message: error.toString(),
        onRetry: () => ref.invalidate(searchTabResultsProvider(query)),
      ),
      data: (result) {
        final coordinates = ref.watch(currentCoordinatesProvider);
        final ads = ref.watch(
          searchAdPlacementsProvider((
            lat: coordinates.latitude,
            lng: coordinates.longitude,
            query: query,
            categoryId: null,
          )),
        );
        final sponsored = ads.maybeWhen(
          data: (placements) =>
              placements.map(AdUiMapper.toSearchResult).toList(),
          orElse: () => const <SearchResultItem>[],
        );
        final isPremium = ref.watch(isPremiumProvider);
        final merged = mergeSearchShopResults(
          products: result.products
              .map(VendorUiMapper.toSearchResultFromProduct)
              .toList(),
          vendors: result.vendors
              .map(VendorUiMapper.toSearchResultFromVendor)
              .toList(),
          sponsored: sponsored,
          capUniqueShops: !isPremium,
        );
        return SearchResultsBody(
          query: query,
          results: merged,
          lockedRegion: null,
          onResultTap: _onResultTap,
          onUnlockPremium: () => context.push(AppRoutes.profilePremium),
          showPremiumUpsell: !isPremium && result.hasMoreShops,
        );
      },
    );
  }

  /// Real posts when the server has any, else one per nearby shop.
  List<ExplorePost> _feedPosts(List<SearchProductHit> productHits) {
    final real = ref.watch(explorePostsProvider).asData?.value ?? const [];
    if (real.isNotEmpty) return real;
    // Without server ranking: followed shops first, then newest.
    final followed = {
      for (final f in ref.watch(profileProvider).favorites) f.vendorId,
    };
    final local = localPostsFromProducts(productHits);
    local.sort((a, b) {
      final byFollow = (followed.contains(b.shop.id) ? 1 : 0).compareTo(
        followed.contains(a.shop.id) ? 1 : 0,
      );
      if (byFollow != 0) return byFollow;
      return (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0));
    });
    return local;
  }

  bool _isFavorite(ExploreTile tile) {
    final shopId = tile.shopId;
    if (shopId == null) return false;
    final override = _favoriteOverrides[shopId];
    if (override != null) return override;
    final favorites = ref.watch(profileProvider).favorites;
    return tile.isFavorite || favorites.any((f) => f.vendorId == shopId);
  }

  Future<void> _toggleFavorite(ExploreTile tile) async {
    final shopId = tile.shopId;
    if (shopId == null) return;
    if (!ref.read(onboardingProvider).isAuthenticated) {
      context.go(AppRoutes.welcome);
      return;
    }
    final next = !_isFavorite(tile);
    setState(() => _favoriteOverrides[shopId] = next);
    try {
      final notifier = ref.read(profileProvider.notifier);
      if (next) {
        await notifier.addFavorite(shopId, name: tile.headerTitle);
      } else {
        await notifier.removeFavorite(shopId);
      }
    } on Object {
      if (!mounted) return;
      setState(() => _favoriteOverrides[shopId] = !next);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not update favourites. Try again.'),
          ),
        );
    }
  }

  String _searchHint(ExploreChipId chip) => switch (chip) {
    ExploreChipId.all => 'Search shops, products, services',
    ExploreChipId.shops => 'Search shops',
    ExploreChipId.products => 'Search products',
    ExploreChipId.food => 'Search food and restaurants',
    ExploreChipId.services => 'Search services',
  };

  List<HomeFolderTab> _exploreFolderTabs() {
    HomeFolderTab tab(ExploreChipId id, String label, {String? asset}) =>
        HomeFolderTab(
          label: label,
          imageAsset: asset,
          icon: asset == null ? LucideIcons.layoutGrid : null,
          onTap: () {
            _focusNode.unfocus();
            setState(() => _selectedChip = id);
          },
        );

    return [
      tab(ExploreChipId.all, 'All'),
      tab(
        ExploreChipId.shops,
        'Shops',
        asset: 'assets/images/home/category_shop.png',
      ),
      tab(
        ExploreChipId.products,
        'Products',
        asset: 'assets/images/home/icons3d/parcel-box.png',
      ),
      tab(
        ExploreChipId.food,
        'Food',
        asset: 'assets/images/home/category_food.png',
      ),
      tab(
        ExploreChipId.services,
        'Services',
        asset: 'assets/images/home/category_services.png',
      ),
    ];
  }

  String? _chipVendorKind(ExploreChipId chip) {
    switch (chip) {
      case ExploreChipId.shops:
      case ExploreChipId.food:
      case ExploreChipId.products:
        return 'SHOP';
      case ExploreChipId.services:
        return 'SERVICE_PROVIDER';
      case ExploreChipId.all:
        return null;
    }
  }
}
