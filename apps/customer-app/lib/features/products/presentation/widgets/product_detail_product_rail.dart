import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/product_models.dart';
import 'product_tile.dart';

class ProductDetailProductRail extends StatelessWidget {
  const ProductDetailProductRail({
    super.key,
    required this.title,
    required this.products,
    required this.wishlistedIds,
    required this.onOpen,
    required this.onAdd,
    required this.onToggleWishlist,
  });

  final String title;
  final List<ProductDetail> products;
  final Set<String> wishlistedIds;
  final ValueChanged<ProductDetail> onOpen;
  final ValueChanged<ProductDetail> onAdd;
  final ValueChanged<ProductDetail> onToggleWishlist;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();
    final r = context.r;
    String pack(ProductDetail product) =>
        (product.quantityLabel ?? product.subtitle).trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            r.screenPadding.left,
            r.rh(8),
            r.screenPadding.right,
            r.rh(12),
          ),
          child: Text(
            title,
            style: GoogleFonts.figtree(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        SizedBox(
          height: ProductTile.height(
            context,
            offer: products.any((p) => p.savingsLabel.isNotEmpty),
            packLabel: products.any((p) => pack(p).isNotEmpty),
            rating: products.any((p) => p.rating > 0),
          ),
          child: ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
            scrollDirection: Axis.horizontal,
            itemCount: products.length,
            separatorBuilder: (_, _) => HGapPx(10),
            itemBuilder: (context, index) {
              final product = products[index];
              final wishlisted = wishlistedIds.contains(product.id);
              return ProductTile(
                name: product.name,
                price: product.salePrice,
                originalPrice: product.mrp == product.salePrice
                    ? null
                    : product.mrp,
                offer: product.savingsLabel.isEmpty
                    ? null
                    : product.savingsLabel.replaceAll(' on MRP', ''),
                packLabel: pack(product).isEmpty ? null : pack(product),
                rating: product.rating,
                imageColor: product.imageColor,
                placeholderIcon: product.placeholderIcon,
                imageUrl: product.imageUrl,
                onTap: () => onOpen(product),
                onAdd: () => onAdd(product),
                imageAction: IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: wishlisted ? 'Remove from wishlist' : 'Save',
                  onPressed: () => onToggleWishlist(product),
                  icon: Icon(
                    wishlisted ? Icons.favorite_rounded : LucideIcons.heart,
                    size: r.sp(16),
                    color: wishlisted ? AppColors.error : AppColors.textPrimary,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
