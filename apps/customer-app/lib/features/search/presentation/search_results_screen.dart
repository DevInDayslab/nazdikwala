import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../ads/application/ad_provider.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../../home/presentation/widgets/home_search_bar.dart';
import '../../home/presentation/widgets/home_search_results_window.dart';
import '../../products/presentation/product_navigation.dart';
import '../../profile/application/profile_provider.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../application/search_provider.dart';
import '../data/search_models.dart';

/// Search on a page of its own: type or speak, results fill the screen.
class SearchResultsScreen extends ConsumerStatefulWidget {
  const SearchResultsScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  late final _controller = TextEditingController(text: widget.initialQuery);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Providers can't change while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialQuery.isEmpty) {
        ref.read(homeDebouncedSearchQueryProvider.notifier).clear();
        _focus.requestFocus();
      } else {
        _submit(widget.initialQuery);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    ref.read(homeDebouncedSearchQueryProvider.notifier).setQuery(value);
  }

  void _submit(String query) {
    final trimmed = query.trim();
    _controller
      ..text = trimmed
      ..selection = TextSelection.collapsed(offset: trimmed.length);
    ref
        .read(homeDebouncedSearchQueryProvider.notifier)
        .setQueryImmediate(trimmed);
    if (trimmed.isEmpty) return;
    _focus.unfocus();
    unawaited(ref.read(searchProvider.notifier).rememberRecent(trimmed));
  }

  void _onResultTap(SearchResultItem item) {
    _focus.unfocus();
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

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            VGapPx(8),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
              child: SizedBox(
                height: HomeSearchBar.heightFor(context),
                child: HomeSearchBar(
                  sideInset: 0,
                  onBack: () => context.canPop()
                      ? context.pop()
                      : context.go(AppRoutes.home),
                  controller: _controller,
                  focusNode: _focus,
                  onChanged: _onChanged,
                  onSubmitted: _submit,
                ),
              ),
            ),
            VGapPx(8),
            Divider(height: r.rh(1), color: AppColors.border),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller,
      builder: (context, value, _) {
        final query = value.text.trim();
        if (query.isEmpty) return _Recents(onSelected: _submit);

        return Consumer(
          builder: (context, ref, _) {
            final debounced = ref.watch(homeDebouncedSearchQueryProvider);
            final results = debounced.isEmpty
                ? null
                : ref.watch(searchResultsProvider(debounced));
            final isPremium = ref.watch(isPremiumProvider);
            return HomeSearchResultsWindow(
              fullPage: true,
              query: query,
              results:
                  results?.maybeWhen(
                    data: (result) => mergeSearchShopResults(
                      products: result.products
                          .map(VendorUiMapper.toSearchResultFromProduct)
                          .toList(),
                      vendors: result.vendors
                          .map(VendorUiMapper.toSearchResultFromVendor)
                          .toList(),
                      capUniqueShops: !isPremium,
                    ),
                    orElse: () => const <SearchResultItem>[],
                  ) ??
                  const [],
              isLoading:
                  debounced != query ||
                  (results != null && results.isLoading && !results.hasValue),
              errorMessage: results?.hasError == true
                  ? results!.error.toString()
                  : null,
              showPremiumUpsell:
                  !isPremium &&
                  (results?.maybeWhen(
                        data: (result) => result.hasMoreShops,
                        orElse: () => false,
                      ) ??
                      false),
              onUnlockPremium: () => context.push(AppRoutes.profilePremium),
              onResultTap: _onResultTap,
            );
          },
        );
      },
    );
  }
}

/// Past searches, or a hint when there are none yet.
class _Recents extends ConsumerWidget {
  const _Recents({required this.onSelected});

  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final recents = ref.watch(searchProvider).recentSearches;
    final style = GoogleFonts.figtree(
      fontSize: r.sp(14),
      color: AppColors.textPrimary,
    );

    if (recents.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(r.rw(32)),
        child: Text(
          'Search for a product, shop or place',
          textAlign: TextAlign.center,
          style: style.copyWith(color: AppColors.textSecondary),
        ),
      );
    }

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(r.rw(20), r.rh(12), r.rw(20), r.rh(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent searches',
                  style: style.copyWith(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                key: const Key('search-recents-clear'),
                onPressed: () =>
                    ref.read(searchProvider.notifier).clearRecents(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.brandOrange,
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerRight,
                  textStyle: style.copyWith(fontWeight: FontWeight.w700),
                ),
                child: const Text('Clear'),
              ),
            ],
          ),
          VGapPx(4),
          Wrap(
            spacing: r.rw(10),
            runSpacing: r.rw(4),
            children: [
              for (final query in recents)
                ActionChip(
                  avatar: const Icon(
                    LucideIcons.history,
                    color: AppColors.textSecondary,
                  ),
                  label: Text(query, overflow: TextOverflow.ellipsis),
                  labelStyle: style.copyWith(fontSize: r.sp(13)),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(r.radiusMd),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(6),
                    vertical: r.rw(8),
                  ),
                  onPressed: () => onSelected(query),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
