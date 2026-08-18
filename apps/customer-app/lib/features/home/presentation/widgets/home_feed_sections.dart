import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import '../../../shops/presentation/shop_navigation.dart';
import 'home_product_card.dart';
import 'home_section_header.dart';
import 'home_seller_card.dart';

class HomeSellersSection extends StatelessWidget {
  const HomeSellersSection({super.key, required this.sellers, this.onSeeAll});

  final List<HomeSellerItem> sellers;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeSectionHeader(
          icon: LucideIcons.store,
          title: 'Top Sellers Nearby',
          subtitle: 'Trusted shops around you',
        ),
        VGapPx(12),
        Padding(
          padding: r.screenPadding.copyWith(top: 0, bottom: 0),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sellers.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: r.rw(10),
              mainAxisSpacing: r.rh(12),
              mainAxisExtent: HomeSellerCard.cardHeight(r),
            ),
            itemBuilder: (context, index) {
              final seller = sellers[index];
              return HomeSellerCard(
                item: seller,
                onTap: () => openShopDetail(
                  context,
                  seller.shopId ?? _shopIdForSeller(seller.name),
                ),
              );
            },
          ),
        ),
        if (onSeeAll != null) ...[
          VGapPx(12),
          Padding(
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            child: _ViewMoreButton(onTap: onSeeAll!),
          ),
        ],
      ],
    );
  }

  String _shopIdForSeller(String name) {
    return switch (name) {
      'Shiv Electronics' => 'shiv-electronics',
      'Maa Tailors' => 'maa-tailors',
      'Fresh Mart' => 'fresh-mart',
      'City Pharmacy' => 'city-pharmacy',
      'Punjabi Dhaba' => 'punjabi-dhaba',
      'Style Studio' => 'style-studio',
      _ => 'shiv-electronics',
    };
  }
}

class _ViewMoreButton extends StatelessWidget {
  const _ViewMoreButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(18)),
        child: Ink(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: r.rh(13)),
          decoration: BoxDecoration(
            color: AppColors.homeNavActive.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(r.rw(18)),
            border: Border.all(
              color: AppColors.homeNavActive.withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'View More',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeNavActive,
                ),
              ),
              HGapPx(4),
              Icon(
                LucideIcons.chevronRight,
                size: r.sp(16),
                color: AppColors.homeNavActive,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeProductsSection extends StatelessWidget {
  const HomeProductsSection({super.key, required this.products, this.onSeeAll});

  final List<HomeProductItem> products;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          icon: LucideIcons.tag,
          title: 'Top Products Nearby',
          subtitle: 'Best deals picked for you',
          onSeeAll: onSeeAll,
        ),
        VGapPx(12),
        SizedBox(
          height: HomeProductCard.gridHeight(r),
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            physics: const BouncingScrollPhysics(),
            itemCount: products.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: HomeProductCard.tileWidth(r),
              mainAxisSpacing: r.rw(10),
              crossAxisSpacing: r.rh(14),
            ),
            itemBuilder: (context, index) {
              return HomeProductCard(item: products[index]);
            },
          ),
        ),
      ],
    );
  }
}
