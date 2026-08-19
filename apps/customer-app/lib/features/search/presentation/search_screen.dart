import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_responsive.dart';
import '../../products/presentation/product_navigation.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../visual_search/presentation/visual_search_camera_modal.dart';
import '../application/search_provider.dart';
import '../data/search_mock_data.dart';
import '../data/search_models.dart';
import 'shop_qr_scanner_modal.dart';
import 'widgets/explore_grid.dart';
import 'widgets/search_body.dart';
import 'widgets/search_input_bar.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  ExploreChipId _selectedChip = ExploreChipId.all;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
    _controller.addListener(_onQueryChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onQueryChanged);
    _focusNode.removeListener(_onFocusChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  SearchNotifier get _search => ref.read(searchProvider.notifier);

  void _onFocusChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onQueryChanged() {
    if (_controller.text.trim().isEmpty &&
        ref.read(searchProvider).hasActiveQuery) {
      _search.clearQuery();
    }
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _submit(String query) {
    _controller
      ..text = query
      ..selection = TextSelection.collapsed(offset: query.length);
    return _search.submit(query);
  }

  void _onPopularSelected(SearchPopularCategory category) {
    final route = category.route;
    if (route != null) {
      context.go(route);
      return;
    }
    _showComingSoon(category.label);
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

  @override
  Widget build(BuildContext context) {
    final search = ref.watch(searchProvider);
    final results = SearchMockData.resultsFor(search.activeQuery);
    final exploring = !search.hasActiveQuery && !_focusNode.hasFocus;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          VGapPx(10),
          SearchInputBar(
            controller: _controller,
            focusNode: _focusNode,
            onSubmitted: _submit,
            onCameraTap: () => VisualSearchCameraModal.show(context),
            onQrTap: () => ShopQrScannerModal.show(context),
          ),
          VGapPx(exploring ? 4 : 18),
          Expanded(
            child: search.hasActiveQuery
                ? SearchResultsBody(
                    query: search.activeQuery,
                    results: results,
                    lockedRegion: SearchMockData.lockedRegion,
                  )
                : _focusNode.hasFocus
                ? SearchDiscoveryBody(
                    recentSearches: search.recentSearches,
                    onRecentSelect: _submit,
                    onRecentRemove: _search.removeRecent,
                    onClearRecents: _search.clearRecents,
                    onTrendingSelect: (tag) => _submit(tag.query),
                    onPopularSelect: _onPopularSelected,
                    onSuggestedSeeAll: () =>
                        context.go(AppRoutes.shopsNearYou),
                  )
                : ExploreGrid(
                    tiles: SearchMockData.exploreTilesFor(_selectedChip),
                    selectedChip: _selectedChip,
                    onChipSelected: (chip) {
                      setState(() => _selectedChip = chip);
                    },
                    onTileTap: _onExploreTileTap,
                  ),
          ),
        ],
      ),
    );
  }
}
