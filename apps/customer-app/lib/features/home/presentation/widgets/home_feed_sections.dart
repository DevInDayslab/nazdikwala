import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import '../../../shops/presentation/shop_navigation.dart';
import 'home_brand_card.dart';
import 'home_product_card.dart';
import 'home_section_header.dart';
import 'home_seller_card.dart';

class HomeSellersSection extends StatelessWidget {
  const HomeSellersSection({
    super.key,
    required this.sellers,
    this.onSeeAll,
  });

  final List<HomeSellerItem> sellers;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final cardWidth = r.rw(130);
    final listHeight = r.rh(168);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          icon: LucideIcons.store,
          title: 'Top Sellers Nearby',
          subtitle: 'Trusted shops around you',
          onSeeAll: onSeeAll,
        ),
        VGapPx(12),
        SizedBox(
          height: listHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            itemCount: sellers.length,
            separatorBuilder: (_, _) => HGapPx(10),
            itemBuilder: (context, index) {
              final seller = sellers[index];
              return HomeSellerCard(
                item: seller,
                width: cardWidth,
                onTap: () => openShopDetail(
                  context,
                  _shopIdForSeller(seller.name),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _shopIdForSeller(String name) {
    return switch (name) {
      'Shiv Electronics' => 'shiv-electronics',
      'Maa Tailors' => 'maa-tailors',
      'Fresh Mart' => 'fresh-mart',
      _ => 'shiv-electronics',
    };
  }
}

class HomeProductsSection extends StatelessWidget {
  const HomeProductsSection({
    super.key,
    required this.products,
    this.onSeeAll,
  });

  final List<HomeProductItem> products;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final cardWidth = r.rw(130);
    final listHeight = HomeProductCard.listHeight(r);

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
          height: listHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            itemCount: products.length,
            separatorBuilder: (_, _) => HGapPx(10),
            itemBuilder: (context, index) {
              return HomeProductCard(
                item: products[index],
                width: cardWidth,
                height: listHeight,
              );
            },
          ),
        ),
      ],
    );
  }
}

class HomeBrandsSection extends StatelessWidget {
  const HomeBrandsSection({
    super.key,
    required this.brands,
    this.onSeeAll,
    this.onBrandTap,
  });

  final List<HomeBrandItem> brands;
  final VoidCallback? onSeeAll;
  final ValueChanged<HomeBrandItem>? onBrandTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final cardSize = HomeBrandCard.cardSize(r);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          icon: LucideIcons.layers,
          title: 'Shop by Brands',
          subtitle: 'Top brands near you',
          onSeeAll: onSeeAll,
        ),
        VGapPx(12),
        SizedBox(
          height: cardSize,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            itemCount: brands.length,
            separatorBuilder: (_, _) => HGapPx(10),
            itemBuilder: (context, index) {
              final brand = brands[index];
              return HomeBrandCard(
                brand: brand,
                onTap: () => onBrandTap?.call(brand),
              );
            },
          ),
        ),
      ],
    );
  }
}
