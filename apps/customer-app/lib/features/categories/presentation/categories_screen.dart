import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../home/presentation/widgets/home_bottom_nav.dart';
import '../../shell/presentation/main_tab_scope.dart';
import '../data/categories_mock_data.dart';
import '../data/categories_models.dart';
import '../../search/presentation/widgets/explore_header.dart';
import 'widgets/categories_widgets.dart';
import '../../home/presentation/widgets/home_search_bar.dart';
import '../../search/application/search_provider.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

bool _categoriesInitialLoading({
  required bool useApi,
  required AsyncValue<dynamic> shopCategories,
  required AsyncValue<dynamic> serviceCategories,
  required AsyncValue<dynamic> shopsDiscovery,
}) {
  if (!useApi) {
    return false;
  }
  bool pending(AsyncValue<dynamic> value) => value.isLoading && !value.hasValue;
  return pending(shopCategories) ||
      pending(serviceCategories) ||
      pending(shopsDiscovery);
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen>
    with TickerProviderStateMixin {
  static const _foodCategorySlugs = {
    'restaurant-food',
    'bakery-sweets',
    'cafe-beverages',
  };

  final _sectionKeys = <String, GlobalKey>{
    for (final chip in CategoriesMockData.chips) chip.sectionId: GlobalKey(),
  };

  String _selectedSectionId = CategoriesMockData.chips.first.sectionId;
  bool _didPrimeGeo = false;
  bool _scrollingToTab = false;

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openSearch() {
    context.go(AppRoutes.search);
  }

  void _searchFor(String query) {
    // The words are searched on Explore; this bar stays empty.
    _searchController.clear();
    ref.read(pendingSearchQueryProvider.notifier).set(query);
    _openSearch();
  }

  void _openDestination({String? shopId, String? route, String? comingSoon}) {
    if (shopId != null && shopId.isNotEmpty) {
      openShopDetail(context, shopId);
      return;
    }
    if (route != null && route.isNotEmpty) {
      context.push(route);
      return;
    }
    _showComingSoon(comingSoon ?? 'This category');
  }

  void _openTile(CategoryTileData item) {
    if (item.lateNight) {
      context.push('${AppRoutes.shopsNearYou}?lateNight=true');
      return;
    }
    final slug = item.categorySlug;
    if (slug != null && slug.isNotEmpty) {
      context.push('${AppRoutes.shopsNearYou}?category=$slug');
      return;
    }
    _openDestination(
      shopId: item.shopId,
      route: item.route,
      comingSoon: item.comingSoon,
    );
  }

  void _openSpotlight(CategorySpotlightStore store) {
    _openDestination(
      shopId: store.shopId,
      route: store.route,
      comingSoon: store.comingSoon,
    );
  }

  Future<void> _scrollToSection(String sectionId) async {
    setState(() => _selectedSectionId = sectionId);
    final key = _sectionKeys[sectionId];
    final target = key?.currentContext;
    if (target == null) {
      return;
    }
    _scrollingToTab = true;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      alignment: 0.08,
    );
    _scrollingToTab = false;
  }

  /// Keeps the selected tab on the section the reader has scrolled to.
  bool _followScroll(ScrollNotification notification) {
    if (_scrollingToTab ||
        notification.depth != 0 ||
        notification is! ScrollUpdateNotification) {
      return false;
    }
    final readingLine = MediaQuery.sizeOf(context).height * 0.4;
    var current = CategoriesMockData.chips.first.sectionId;
    for (final chip in CategoriesMockData.chips) {
      final box = _sectionKeys[chip.sectionId]?.currentContext
          ?.findRenderObject();
      if (box is RenderBox &&
          box.attached &&
          box.localToGlobal(Offset.zero).dy <= readingLine) {
        current = chip.sectionId;
      }
    }
    if (current != _selectedSectionId) {
      setState(() => _selectedSectionId = current);
    }
    return false;
  }

  List<CategorySectionData> _sections(
    List<CategoryTileData> shopTiles,
    List<CategoryTileData> serviceTiles,
    List<CategoryTileData> foodTiles,
  ) {
    return CategoriesMockData.sections.map((section) {
      if (section.id == 'shop') {
        return CategorySectionData(
          id: section.id,
          title: section.title,
          items: shopTiles,
        );
      }
      if (section.id == 'services') {
        return CategorySectionData(
          id: section.id,
          title: section.title,
          items: serviceTiles,
        );
      }
      if (section.id == 'food') {
        return CategorySectionData(
          id: section.id,
          title: section.title,
          items: foodTiles,
        );
      }
      return section;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return MainTabScope(
      tab: HomeNavItem.categories,
      placeholder: const ColoredBox(color: AppColors.homeBg),
      child: _buildActiveTab(context),
    );
  }

  Widget _buildActiveTab(BuildContext context) {
    if (!_didPrimeGeo) {
      _didPrimeGeo = true;
      Future.microtask(() => ref.read(geoLocationProvider.future));
    }
    final shopCategories = ref.watch(discoveryCategoriesProvider('SHOP'));
    final serviceCategories = ref.watch(
      discoveryCategoriesProvider('SERVICE_PROVIDER'),
    );

    final shopTiles = shopCategories.maybeWhen(
      data: (categories) {
        final tiles = categories
            .where((category) => !_foodCategorySlugs.contains(category.slug))
            .map(VendorUiMapper.toCategoryTile)
            .toList();
        if (tiles.isEmpty) {
          return AppConfig.useApi
              ? const <CategoryTileData>[]
              : CategoriesMockData.shopNearby.items;
        }
        return tiles;
      },
      orElse: () => AppConfig.useApi
          ? const <CategoryTileData>[]
          : CategoriesMockData.shopNearby.items,
    );
    final foodTiles = shopCategories.maybeWhen(
      data: (categories) {
        final tiles = categories
            .where((category) => _foodCategorySlugs.contains(category.slug))
            .map(VendorUiMapper.toCategoryTile)
            .toList();
        if (tiles.isEmpty) {
          return AppConfig.useApi
              ? const <CategoryTileData>[]
              : CategoriesMockData.foodDining.items;
        }
        return tiles;
      },
      orElse: () => AppConfig.useApi
          ? const <CategoryTileData>[]
          : CategoriesMockData.foodDining.items,
    );
    final serviceTiles = serviceCategories.maybeWhen(
      data: (categories) {
        final tiles = categories.map(VendorUiMapper.toCategoryTile).toList();
        if (tiles.isEmpty) {
          return AppConfig.useApi
              ? const <CategoryTileData>[]
              : CategoriesMockData.homeServices.items;
        }
        return tiles;
      },
      orElse: () => AppConfig.useApi
          ? const <CategoryTileData>[]
          : CategoriesMockData.homeServices.items,
    );
    final shopsDiscovery = ref.watch(
      discoveryResultProvider(shopsDiscoveryParams),
    );
    final spotlightStores = shopsDiscovery.maybeWhen(
      data: (result) {
        if (result.vendors.isEmpty) {
          return AppConfig.useApi
              ? const <CategorySpotlightStore>[]
              : CategoriesMockData.spotlightStores;
        }
        return result.vendors
            .take(4)
            .map(VendorUiMapper.toCategorySpotlight)
            .toList();
      },
      orElse: () => AppConfig.useApi
          ? const <CategorySpotlightStore>[]
          : CategoriesMockData.spotlightStores,
    );
    final lifestylePicks = shopsDiscovery.maybeWhen(
      data: (result) {
        if (result.sponsored.isEmpty) {
          return AppConfig.useApi
              ? const <CategorySpotlightStore>[]
              : CategoriesMockData.lifestylePicks;
        }
        return result.sponsored
            .take(4)
            .map(VendorUiMapper.toCategorySpotlight)
            .toList();
      },
      orElse: () => AppConfig.useApi
          ? const <CategorySpotlightStore>[]
          : CategoriesMockData.lifestylePicks,
    );
    final initialLoading = _categoriesInitialLoading(
      useApi: AppConfig.useApi,
      shopCategories: shopCategories,
      serviceCategories: serviceCategories,
      shopsDiscovery: shopsDiscovery,
    );
    final sections = _sections(shopTiles, serviceTiles, foodTiles);
    final experienceItems = CategoriesMockData.experiences.items;
    final visibleChips = CategoriesMockData.chips.where((chip) {
      switch (chip.sectionId) {
        case 'shop':
          return shopTiles.isNotEmpty;
        case 'services':
          return serviceTiles.isNotEmpty;
        case 'food':
          return foodTiles.isNotEmpty;
        case 'jobs':
          return CategoriesMockData.jobsNearby.items.isNotEmpty;
        case 'lifestyle':
          return lifestylePicks.isNotEmpty;
        case 'experiences':
          return experienceItems.isNotEmpty;
        default:
          return true;
      }
    }).toList();
    final headerChips = initialLoading
        ? CategoriesMockData.chips
        : visibleChips;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        // Shows behind the status bar, above the header.
        backgroundColor: AppColors.headerTop,
        body: SafeArea(
          bottom: false,
          child: ColoredBox(
            color: AppColors.homeBg,
            child: NotificationListener<ScrollNotification>(
              onNotification: _followScroll,
              child: CustomScrollView(
                key: const Key('categories-scroll'),
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: ExploreHeaderDelegate(
                      tabs: [
                        for (final chip in headerChips)
                          categoriesFolderTabFor(
                            chip,
                            onTap: initialLoading
                                ? null
                                : () => _scrollToSection(chip.sectionId),
                          ),
                      ],
                      selectedIndex: headerChips
                          .indexWhere((c) => c.sectionId == _selectedSectionId)
                          .clamp(0, headerChips.length - 1),
                      searchBar: HomeSearchBar(
                        controller: _searchController,
                        onTap: _openSearch,
                        onSubmitted: _searchFor,
                      ),
                      extent: ExploreHeaderDelegate.extentFor(context),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) =>
                          FadeTransition(opacity: animation, child: child),
                      child: initialLoading
                          ? const CategoriesBrowseSkeleton(
                              key: ValueKey('categories-browse-loading'),
                            )
                          : Column(
                              key: const ValueKey('categories-browse-loaded'),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox.shrink(key: _sectionKeys['all']),
                                if (spotlightStores.isNotEmpty) ...[
                                  const CategoriesSectionTitle(
                                    title: 'Stores in spotlight',
                                  ),
                                  CategoriesSpotlightRow(
                                    key: const Key('spotlight-stores'),
                                    stores: spotlightStores,
                                    onTap: _openSpotlight,
                                  ),
                                ],
                                for (final section in sections)
                                  if (section.items.isNotEmpty) ...[
                                    KeyedSubtree(
                                      key: _sectionKeys[section.id],
                                      child: CategoriesSectionTitle(
                                        title: section.title,
                                      ),
                                    ),
                                    CategoriesTileRow(
                                      items: section.items,
                                      onTap: _openTile,
                                    ),
                                  ],
                                if (lifestylePicks.isNotEmpty) ...[
                                  KeyedSubtree(
                                    key: _sectionKeys['lifestyle'],
                                    child: const CategoriesSectionTitle(
                                      title: 'Picks for your lifestyle',
                                    ),
                                  ),
                                  CategoriesSpotlightRow(
                                    key: const Key('lifestyle-picks'),
                                    stores: lifestylePicks,
                                    onTap: _openSpotlight,
                                  ),
                                ],
                                if (experienceItems.isNotEmpty) ...[
                                  KeyedSubtree(
                                    key: _sectionKeys['experiences'],
                                    child: CategoriesSectionTitle(
                                      title:
                                          CategoriesMockData.experiences.title,
                                    ),
                                  ),
                                  CategoriesTileRow(
                                    items: experienceItems,
                                    onTap: _openTile,
                                  ),
                                ],
                                VGapPx(28),
                              ],
                            ),
                    ),
                  ),
                  // Clear the floating bottom bar (shell uses extendBody).
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: MediaQuery.paddingOf(context).bottom,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
