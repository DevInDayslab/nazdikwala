import 'package:flutter/material.dart';

import '../../../../core/theme/app_responsive.dart';
import '../../../products/presentation/product_navigation.dart';
import '../../../products/presentation/widgets/product_tile.dart';
import '../../data/home_feed_models.dart';

/// Product tile for the "Trending on Gloxal" row.
class HomeTrendingCard extends StatelessWidget {
  const HomeTrendingCard({
    super.key,
    required this.item,
    this.cartQuantity = 0,
    this.onAdd,
    this.onIncrement,
    this.onDecrement,
    this.tileWidth,
  });

  final HomeProductItem item;
  final int cartQuantity;
  final VoidCallback? onAdd;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  /// For grids; rows use [width].
  final double? tileWidth;

  static double width(AppResponsive r) => ProductTile.width(r);

  static double height(BuildContext context, {bool rated = true}) =>
      ProductTile.height(context, rating: rated);

  @override
  Widget build(BuildContext context) {
    final hasDiscount = item.discountPercent > 0;
    return ProductTile(
      tileWidth: tileWidth,
      name: item.name,
      price: item.salePrice,
      originalPrice: hasDiscount ? item.originalPrice : null,
      offer: hasDiscount ? '${item.discountPercent}% OFF' : null,
      rating: item.rating,
      imageColor: item.imageColor,
      placeholderIcon: item.placeholderIcon,
      imageUrl: item.imageUrl,
      onTap: () => openProductDetail(context, item.id),
      quantity: cartQuantity,
      onAdd: onAdd,
      onIncrement: onIncrement,
      onDecrement: onDecrement,
    );
  }
}
