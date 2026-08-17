import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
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

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: r.screenPadding.copyWith(top: r.rh(4), bottom: 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: Icon(
                      LucideIcons.arrowLeft,
                      size: r.iconMd,
                      color: AppColors.textPrimary,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: r.screenPadding.copyWith(top: 0, bottom: 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Shops Near You',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(24),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  VGapPx(4),
                  Text(
                    'Find the best shops around you',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            VGapPx(16),
            const ShopsSearchBar(),
            VGapPx(12),
            ShopsFilterChips(
              selected: _selectedFilter,
              onSelected: (value) => setState(() => _selectedFilter = value),
            ),
            VGapPx(16),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ShopsSectionHeader(title: 'Sponsored Shops'),
                    VGapPx(12),
                    SizedBox(
                      height: SponsoredShopCard.listHeight(r),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                        itemCount: ShopsMockData.sponsoredShops.length,
                        separatorBuilder: (_, _) => HGapPx(10),
                        itemBuilder: (context, index) {
                          return SponsoredShopCard(
                            shop: ShopsMockData.sponsoredShops[index],
                          );
                        },
                      ),
                    ),
                    VGapPx(20),
                    ShopsSectionHeader(
                      title: 'Top Rated Near You',
                      icon: LucideIcons.star,
                      iconColor: AppColors.brandOrange,
                    ),
                    VGapPx(12),
                    SizedBox(
                      height: TopRatedShopCard.listHeight(r),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                        itemCount: ShopsMockData.topRatedShops.length,
                        separatorBuilder: (_, _) => HGapPx(10),
                        itemBuilder: (context, index) {
                          return TopRatedShopCard(
                            shop: ShopsMockData.topRatedShops[index],
                          );
                        },
                      ),
                    ),
                    VGapPx(20),
                    const ShopsSectionHeader(
                      title: 'All Shops Near You',
                      showSeeAll: false,
                    ),
                    VGapPx(12),
                    ShopsQuickFilterChips(
                      selected: _selectedQuickFilter,
                      onSelected: (value) {
                        setState(() => _selectedQuickFilter = value);
                      },
                    ),
                    VGapPx(12),
                    ...ShopsMockData.allShops.map(
                      (shop) => Padding(
                        padding: EdgeInsets.only(bottom: r.rh(10)),
                        child: ShopListCard(shop: shop),
                      ),
                    ),
                    VGapPx(16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
