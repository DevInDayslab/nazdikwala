import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import 'home_product_card.dart';
import 'home_section_header.dart';
import 'home_seller_card.dart';

class HomeSellersSection extends StatelessWidget {
  const HomeSellersSection({
    super.key,
    required this.sellers,
  });

  final List<HomeSellerItem> sellers;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final cardWidth = r.rw(118);
    final listHeight = r.rh(148);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          icon: LucideIcons.mapPin,
          title: 'Top Sellers Nearby',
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
              return HomeSellerCard(
                item: sellers[index],
                width: cardWidth,
              );
            },
          ),
        ),
      ],
    );
  }
}

class HomeProductsSection extends StatelessWidget {
  const HomeProductsSection({
    super.key,
    required this.products,
  });

  final List<HomeProductItem> products;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final cardWidth = r.rw(118);
    final listHeight = HomeProductCard.listHeight(r);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          icon: LucideIcons.tag,
          title: 'Top Products Nearby',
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
