import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../data/shops_models.dart';
import 'widgets/shops_cards.dart';
import 'widgets/shops_filter_chips.dart';
import 'widgets/shops_header_widgets.dart';

class ShopsNearYouScreen extends ConsumerStatefulWidget {
  const ShopsNearYouScreen({super.key, this.initialCategorySlug});

  final String? initialCategorySlug;

  @override
  ConsumerState<ShopsNearYouScreen> createState() => _ShopsNearYouScreenState();
}

class _ShopsNearYouScreenState extends ConsumerState<ShopsNearYouScreen> {
  ShopsFilterType _selectedFilter = ShopsFilterType.nearby;
  ShopsQuickFilterType _selectedQuickFilter = ShopsQuickFilterType.quickFilters;
  bool _didAutoRetry = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(geoLocationProvider.future));
  }

  DiscoveryQueryParams get _queryParams {
    var params = shopsDiscoveryParams.copyWith(
      category: widget.initialCategorySlug,
    );

    switch (_selectedFilter) {
      case ShopsFilterType.topRated:
        params = params.copyWith(sortBy: 'topRated');
      case ShopsFilterType.nearby:
      case ShopsFilterType.favorites:
      case ShopsFilterType.deals:
        break;
    }

    switch (_selectedQuickFilter) {
      case ShopsQuickFilterType.openNow:
        params = params.copyWith(openNow: true);
      case ShopsQuickFilterType.underOneKm:
        params = params.copyWith(radiusMeters: 1000);
      case ShopsQuickFilterType.quickFilters:
        break;
    }

    return params;
  }

  void _openSearch() {
    context.go(AppRoutes.search);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final discovery = ref.watch(discoveryResultProvider(_queryParams));

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: discovery.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) {
            if (!_didAutoRetry) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || _didAutoRetry) return;
                setState(() => _didAutoRetry = true);
                ref.invalidate(discoveryResultProvider(_queryParams));
              });
              return const Center(child: CircularProgressIndicator());
            }
            return _ErrorState(
              message: error.toString(),
              onRetry: () {
                setState(() => _didAutoRetry = false);
                ref.invalidate(discoveryResultProvider(_queryParams));
              },
              onBack: () => context.pop(),
            );
          },
          data: (result) {
            final sponsored = result.sponsored
                .map(VendorUiMapper.toShopItem)
                .toList();
            final topRated = [...result.vendors]
              ..sort((a, b) => b.rating.compareTo(a.rating));
            final topRatedShops = topRated
                .take(6)
                .map(VendorUiMapper.toShopItem)
                .toList();
            final allShops = result.vendors
                .map(VendorUiMapper.toShopItem)
                .toList();

            if (sponsored.isEmpty &&
                topRatedShops.isEmpty &&
                allShops.isEmpty) {
              return _EmptyState(onRetry: () {
                ref.invalidate(discoveryResultProvider(_queryParams));
              });
            }

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      r.rw(4),
                      r.rh(8),
                      r.screenPadding.right,
                      0,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: Icon(
                            LucideIcons.arrowLeft,
                            size: r.iconMd,
                            color: AppColors.textPrimary,
                          ),
                          style: IconButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size(r.rw(40), r.rw(40)),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                        HGapPx(8),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(top: r.rh(8)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Shops Near You',
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(22),
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                    height: 1.15,
                                  ),
                                ),
                                VGapPx(2),
                                Text(
                                  'Find the best shops around you',
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(13),
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.textMuted,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: VGapPx(12)),
                SliverToBoxAdapter(child: ShopsSearchBar(onTap: _openSearch)),
                SliverToBoxAdapter(child: VGapPx(12)),
                SliverToBoxAdapter(
                  child: ShopsFilterChips(
                    selected: _selectedFilter,
                    onSelected: (value) => setState(() => _selectedFilter = value),
                  ),
                ),
                SliverToBoxAdapter(child: VGapPx(18)),
                if (sponsored.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: ShopsSectionHeader(title: 'Sponsored Shops'),
                  ),
                  SliverToBoxAdapter(child: VGapPx(12)),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: SponsoredShopCard.listHeight(r),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                        itemCount: sponsored.length,
                        separatorBuilder: (_, _) => HGapPx(12),
                        itemBuilder: (context, index) {
                          return SponsoredShopCard(shop: sponsored[index]);
                        },
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: VGapPx(20)),
                ],
                if (topRatedShops.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: ShopsSectionHeader(
                      title: 'Top Rated Near You',
                      icon: LucideIcons.star,
                      iconColor: AppColors.brandOrange,
                    ),
                  ),
                  SliverToBoxAdapter(child: VGapPx(12)),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: TopRatedShopCard.listHeight(r),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                        itemCount: topRatedShops.length,
                        separatorBuilder: (_, _) => HGapPx(12),
                        itemBuilder: (context, index) {
                          return TopRatedShopCard(shop: topRatedShops[index]);
                        },
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: VGapPx(20)),
                ],
                const SliverToBoxAdapter(
                  child: ShopsSectionHeader(
                    title: 'All Shops Near You',
                    showSeeAll: false,
                  ),
                ),
                SliverToBoxAdapter(child: VGapPx(12)),
                SliverToBoxAdapter(
                  child: ShopsQuickFilterChips(
                    selected: _selectedQuickFilter,
                    onSelected: (value) {
                      setState(() => _selectedQuickFilter = value);
                    },
                  ),
                ),
                SliverToBoxAdapter(child: VGapPx(12)),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    r.screenPadding.left,
                    0,
                    r.screenPadding.right,
                    r.rh(24),
                  ),
                  sliver: SliverList.separated(
                    itemCount: allShops.length,
                    separatorBuilder: (_, _) => VGapPx(10),
                    itemBuilder: (context, index) {
                      return ShopListCard(shop: allShops[index]);
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('No shops found nearby'),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
    this.onBack,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
            if (onBack != null) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: onBack, child: const Text('Go back')),
            ],
          ],
        ),
      ),
    );
  }
}
