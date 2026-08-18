import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../visual_search/presentation/visual_search_camera_modal.dart';
import 'shop_qr_scanner_modal.dart';
import '../application/search_provider.dart';
import '../data/search_mock_data.dart';
import '../data/search_models.dart';
import 'widgets/search_header.dart';
import 'widgets/search_input_bar.dart';
import 'widgets/search_locked_section.dart';
import 'widgets/search_popular_section.dart';
import 'widgets/search_premium_card.dart';
import 'widgets/search_recent_section.dart';
import 'widgets/search_result_card.dart';
import 'widgets/search_suggested_section.dart';
import 'widgets/search_trending_section.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  SearchNotifier get _search => ref.read(searchProvider.notifier);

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

  Future<void> _clearQuery() {
    _controller.clear();
    return _search.clearQuery();
  }

  void _onPopularSelected(SearchPopularCategory category) {
    final route = category.route;
    if (route != null) {
      context.push(route);
      return;
    }
    _showComingSoon(category.label);
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = ref.watch(onboardingProvider);
    final search = ref.watch(searchProvider);
    final city = onboarding.city.isNotEmpty ? onboarding.city : 'Bhopal';
    final results = SearchMockData.resultsFor(search.activeQuery);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          SearchHeader(
            city: city,
            onLocationTap: () => _showComingSoon('Change location'),
          ),
          VGapPx(14),
          SearchInputBar(
            controller: _controller,
            onSubmitted: _submit,
            onClear: _clearQuery,
            onCameraTap: () => VisualSearchCameraModal.show(context),
            onQrTap: () => ShopQrScannerModal.show(context),
          ),
          VGapPx(18),
          Expanded(
            child: search.hasActiveQuery
                ? _SearchResultsBody(
                    query: search.activeQuery,
                    results: results,
                    lockedRegion: SearchMockData.lockedRegion,
                  )
                : _SearchDiscoveryBody(
                    recentSearches: search.recentSearches,
                    onRecentSelect: _submit,
                    onRecentRemove: _search.removeRecent,
                    onClearRecents: _search.clearRecents,
                    onTrendingSelect: (tag) => _submit(tag.query),
                    onPopularSelect: _onPopularSelected,
                    onSuggestedSeeAll: () =>
                        context.push(AppRoutes.shopsNearYou),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SearchDiscoveryBody extends StatelessWidget {
  const _SearchDiscoveryBody({
    required this.recentSearches,
    this.onRecentSelect,
    this.onRecentRemove,
    this.onClearRecents,
    this.onTrendingSelect,
    this.onPopularSelect,
    this.onSuggestedSeeAll,
  });

  final List<String> recentSearches;
  final ValueChanged<String>? onRecentSelect;
  final ValueChanged<String>? onRecentRemove;
  final VoidCallback? onClearRecents;
  final ValueChanged<SearchTrendingTag>? onTrendingSelect;
  final ValueChanged<SearchPopularCategory>? onPopularSelect;
  final VoidCallback? onSuggestedSeeAll;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(bottom: context.r.rh(16)),
      children: [
        SearchRecentSection(
          searches: recentSearches,
          onSelect: onRecentSelect,
          onRemove: onRecentRemove,
          onClearAll: onClearRecents,
        ),
        VGapPx(18),
        SearchTrendingSection(
          tags: SearchMockData.trending,
          onSelect: onTrendingSelect,
        ),
        VGapPx(22),
        SearchPopularSection(
          categories: SearchMockData.popularCategories,
          onSelect: onPopularSelect,
        ),
        VGapPx(22),
        SearchSuggestedSection(
          sellers: SearchMockData.suggestedSellers,
          onSeeAll: onSuggestedSeeAll,
        ),
      ],
    );
  }
}

class _SearchResultsBody extends StatelessWidget {
  const _SearchResultsBody({
    required this.query,
    required this.results,
    required this.lockedRegion,
  });

  final String query;
  final List<SearchResultItem> results;
  final SearchLockedRegionData lockedRegion;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    if (results.isEmpty) {
      return _EmptyResults(query: query);
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(bottom: r.rh(16)),
      children: [
        Padding(
          padding: r.screenPadding.copyWith(top: 0, bottom: 0),
          child: Text(
            '${results.length} results for "$query"',
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ),
        VGapPx(12),
        ...results.map(
          (result) => Padding(
            padding: EdgeInsets.only(bottom: r.rh(12)),
            child: SearchResultCard(
              item: result,
              onChatSeller: () => openSellerChat(context, result.sellerName),
            ),
          ),
        ),
        const SearchPremiumCard(),
        VGapPx(16),
        SearchLockedSection(data: lockedRegion),
      ],
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.searchX,
              size: r.sp(36),
              color: AppColors.textMuted,
            ),
            VGapPx(12),
            Text(
              'No matches for "$query"',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(6),
            Text(
              'Try a nearby shop, product, or service.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
