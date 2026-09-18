import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../ads/application/ad_provider.dart';
import '../../../home/data/home_feed_models.dart';
import '../../../messages/presentation/messages_navigation.dart';
import '../../data/search_models.dart';
import 'search_locked_section.dart';
import 'search_popular_section.dart';
import 'search_premium_card.dart';
import 'search_recent_section.dart';
import 'search_result_card.dart';
import 'search_suggested_section.dart';
import 'search_trending_section.dart';

class SearchDiscoveryBody extends StatelessWidget {
  const SearchDiscoveryBody({
    super.key,
    required this.recentSearches,
    this.suggestedSellers = const [],
    this.trending = const [],
    this.popularCategories = const [],
    this.onRecentSelect,
    this.onRecentRemove,
    this.onClearRecents,
    this.onTrendingSelect,
    this.onPopularSelect,
    this.onSuggestedSeeAll,
  });

  final List<String> recentSearches;
  final List<HomeSellerItem> suggestedSellers;
  final List<SearchTrendingTag> trending;
  final List<SearchPopularCategory> popularCategories;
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
          tags: trending,
          onSelect: onTrendingSelect,
        ),
        VGapPx(22),
        SearchPopularSection(
          categories: popularCategories,
          onSelect: onPopularSelect,
        ),
        VGapPx(22),
        SearchSuggestedSection(
          sellers: suggestedSellers,
          onSeeAll: onSuggestedSeeAll,
        ),
      ],
    );
  }
}

class SearchResultsBody extends StatelessWidget {
  const SearchResultsBody({
    super.key,
    required this.query,
    required this.results,
    this.lockedRegion,
    this.onResultTap,
    this.onUnlockPremium,
    this.showPremiumUpsell = false,
  });

  final String query;
  final List<SearchResultItem> results;
  final SearchLockedRegionData? lockedRegion;
  final ValueChanged<SearchResultItem>? onResultTap;
  final VoidCallback? onUnlockPremium;
  final bool showPremiumUpsell;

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
            child: result.adId == null
                ? SearchResultCard(
                    item: result,
                    onTap: () => onResultTap?.call(result),
                    onChatSeller: () =>
                        openSellerChat(context, result.sellerName),
                  )
                : _SponsoredSearchResultTile(
                    adId: result.adId!,
                    child: SearchResultCard(
                      item: result,
                      onTap: () => onResultTap?.call(result),
                      onChatSeller: () =>
                          openSellerChat(context, result.sellerName),
                    ),
                  ),
          ),
        ),
        if (showPremiumUpsell) SearchPremiumCard(onUnlockPremium: onUnlockPremium),
        if (lockedRegion != null) ...[
          VGapPx(16),
          SearchLockedSection(data: lockedRegion!),
        ],
      ],
    );
  }
}

class SearchErrorBody extends StatelessWidget {
  const SearchErrorBody({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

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
              LucideIcons.wifiOff,
              size: r.sp(36),
              color: AppColors.error,
            ),
            VGapPx(12),
            Text(
              'Couldn’t load results',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
            if (onRetry != null) ...[
              VGapPx(16),
              TextButton(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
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

class _SponsoredSearchResultTile extends ConsumerStatefulWidget {
  const _SponsoredSearchResultTile({
    required this.adId,
    required this.child,
  });

  final String adId;
  final Widget child;

  @override
  ConsumerState<_SponsoredSearchResultTile> createState() =>
      _SponsoredSearchResultTileState();
}

class _SponsoredSearchResultTileState
    extends ConsumerState<_SponsoredSearchResultTile> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adTrackingProvider).trackImpression(widget.adId);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
