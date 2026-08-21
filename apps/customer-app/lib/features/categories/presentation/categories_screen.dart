import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../visual_search/presentation/visual_search_camera_modal.dart';
import '../data/categories_mock_data.dart';
import '../data/categories_models.dart';
import 'widgets/categories_widgets.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _sectionKeys = <String, GlobalKey>{
    for (final chip in CategoriesMockData.chips) chip.sectionId: GlobalKey(),
  };

  String _selectedSectionId = CategoriesMockData.chips.first.sectionId;

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openSearch() {
    context.go(AppRoutes.search);
  }

  void _openDestination({String? shopId, String? route, String? comingSoon}) {
    if (shopId != null && shopId.isNotEmpty) {
      openShopDetail(context, shopId);
      return;
    }
    if (route != null && route.isNotEmpty) {
      context.go(route);
      return;
    }
    _showComingSoon(comingSoon ?? 'This category');
  }

  void _openTile(CategoryTileData item) {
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
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      alignment: 0.08,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          key: const Key('categories-scroll'),
          physics: const BouncingScrollPhysics(),
          slivers: [
            PinnedHeaderSliver(
              child: ColoredBox(
                color: AppColors.homeBg,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: r.rh(8)),
                  child: CategoriesSearchBar(
                    onTap: _openSearch,
                    onCameraTap: () => VisualSearchCameraModal.show(context),
                  ),
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: CategoriesChipHeaderDelegate(
                chips: CategoriesMockData.chips,
                selectedSectionId: _selectedSectionId,
                onSelected: _scrollToSection,
                maxExtent: CategoriesChipHeaderDelegate.maxExtentFor(context),
                minExtent: CategoriesChipHeaderDelegate.minExtentFor(context),
              ),
            ),
            for (final section in CategoriesMockData.sections) ...[
              SliverToBoxAdapter(
                key: _sectionKeys[section.id],
                child: CategoriesSectionTitle(title: section.title),
              ),
              SliverToBoxAdapter(
                child: CategoriesTileRow(
                  items: section.items,
                  onTap: _openTile,
                  rows: section.items.length >= 6 ? 2 : 1,
                ),
              ),
            ],
            SliverToBoxAdapter(
              key: _sectionKeys['spotlight'],
              child: const CategoriesSectionTitle(
                title: 'Stores in spotlight',
              ),
            ),
            SliverToBoxAdapter(
              child: CategoriesSpotlightRow(
                key: const Key('spotlight-stores'),
                stores: CategoriesMockData.spotlightStores,
                onTap: _openSpotlight,
              ),
            ),
            SliverToBoxAdapter(
              key: _sectionKeys['lifestyle'],
              child: const CategoriesSectionTitle(
                title: 'Picks for your lifestyle',
              ),
            ),
            SliverToBoxAdapter(
              child: CategoriesSpotlightRow(
                key: const Key('lifestyle-picks'),
                stores: CategoriesMockData.lifestylePicks,
                onTap: _openSpotlight,
              ),
            ),
            SliverToBoxAdapter(
              key: _sectionKeys['experiences'],
              child: CategoriesSectionTitle(
                title: CategoriesMockData.experiences.title,
              ),
            ),
            SliverToBoxAdapter(
              child: CategoriesTileRow(
                items: CategoriesMockData.experiences.items,
                onTap: _openTile,
              ),
            ),
            SliverToBoxAdapter(child: VGapPx(28)),
          ],
        ),
      ),
    );
  }
}
