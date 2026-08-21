import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../data/shops_mock_data.dart';
import '../data/shops_models.dart';
import 'widgets/shops_cards.dart';
import 'widgets/shops_filter_chips.dart';
import 'widgets/shops_header_widgets.dart';

class ShopsNearYouScreen extends StatefulWidget {
  const ShopsNearYouScreen({super.key});

  @override
  State<ShopsNearYouScreen> createState() => _ShopsNearYouScreenState();
}

class _ShopsNearYouScreenState extends State<ShopsNearYouScreen> {
  ShopsFilterType _selectedFilter = ShopsFilterType.nearby;
  ShopsQuickFilterType _selectedQuickFilter = ShopsQuickFilterType.quickFilters;

  void _openSearch() {
    context.go(AppRoutes.search);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: r.headerPadding(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppBackButton(onPressed: () => context.pop()),
                        SizedBox(width: r.headerBackGap),
                        Expanded(
                          child: Text(
                            'Shops Near You',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(22),
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.only(left: r.rw(48)),
                      child: Text(
                        'Find the best shops around you',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textMuted,
                          height: 1.3,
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
                  itemCount: ShopsMockData.sponsoredShops.length,
                  separatorBuilder: (_, _) => HGapPx(12),
                  itemBuilder: (context, index) {
                    return SponsoredShopCard(
                      shop: ShopsMockData.sponsoredShops[index],
                    );
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(child: VGapPx(20)),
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
                  itemCount: ShopsMockData.topRatedShops.length,
                  separatorBuilder: (_, _) => HGapPx(12),
                  itemBuilder: (context, index) {
                    return TopRatedShopCard(
                      shop: ShopsMockData.topRatedShops[index],
                    );
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(child: VGapPx(20)),
            SliverToBoxAdapter(
              child: ShopsSectionHeader(
                title: 'All Shops Near You',
                showSeeAll: false,
                padding: r.homePadding.copyWith(top: 0, bottom: 0),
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
                r.homePadding.left,
                0,
                r.homePadding.right,
                r.rh(24),
              ),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: r.rw(10),
                  mainAxisSpacing: r.rh(12),
                  mainAxisExtent: ShopListCard.cardHeight(r),
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    return ShopListCard(shop: ShopsMockData.allShops[index]);
                  },
                  childCount: ShopsMockData.allShops.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
