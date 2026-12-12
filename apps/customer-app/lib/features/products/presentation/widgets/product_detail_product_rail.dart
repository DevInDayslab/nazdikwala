import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/product_models.dart';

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
          height: r.rh(292),
          child: ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
            scrollDirection: Axis.horizontal,
            itemCount: products.length,
            separatorBuilder: (_, _) => HGapPx(10),
            itemBuilder: (context, index) {
              final product = products[index];
              return _RailCard(
                product: product,
                wishlisted: wishlistedIds.contains(product.id),
                onOpen: () => onOpen(product),
                onAdd: () => onAdd(product),
                onToggleWishlist: () => onToggleWishlist(product),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RailCard extends StatelessWidget {
  const _RailCard({
    required this.product,
    required this.wishlisted,
    required this.onOpen,
    required this.onAdd,
    required this.onToggleWishlist,
  });

  final ProductDetail product;
  final bool wishlisted;
  final VoidCallback onOpen;
  final VoidCallback onAdd;
  final VoidCallback onToggleWishlist;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final width = r.rw(148);

    return SizedBox(
      width: width,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(r.radiusLg),
          child: Padding(
            padding: EdgeInsets.all(r.rw(8)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: r.rw(112),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: HomeCardImage(
                          width: width,
                          height: r.rw(112),
                          imageColor: product.imageColor,
                          placeholderIcon: product.placeholderIcon,
                          imageUrl: product.imageUrl,
                          borderRadius: BorderRadius.circular(r.radiusMd),
                        ),
                      ),
                      Positioned(
                        top: r.rh(4),
                        right: r.rw(4),
                        child: GestureDetector(
                          onTap: onToggleWishlist,
                          child: Icon(
                            wishlisted
                                ? Icons.favorite_rounded
                                : LucideIcons.heart,
                            size: r.sp(18),
                            color: wishlisted
                                ? AppColors.error
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: r.rh(6),
                        child: Center(child: _AddChip(onTap: onAdd)),
                      ),
                    ],
                  ),
                ),
                VGapPx(8),
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.rw(7),
                        vertical: r.rh(3),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.promoNearYou,
                        borderRadius: BorderRadius.circular(r.rw(6)),
                      ),
                      child: Text(
                        product.salePrice,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    HGapPx(6),
                    Expanded(
                      child: Text(
                        product.mrp,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ),
                  ],
                ),
                if (product.savingsLabel.isNotEmpty) ...[
                  VGapPx(2),
                  Text(
                    product.savingsLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w700,
                      color: AppColors.promoGreen,
                    ),
                  ),
                ],
                VGapPx(6),
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                VGapPx(2),
                Text(
                  product.quantityLabel ?? product.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                VGapPx(4),
                Row(
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: r.sp(12),
                      color: AppColors.promoGreen,
                    ),
                    HGapPx(2),
                    Text(
                      '${product.rating.toStringAsFixed(1)}(${product.reviewCountLabel})',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddChip extends StatelessWidget {
  const _AddChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(r.radiusXl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusXl),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(16),
            vertical: r.rh(5),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.radiusXl),
            border: Border.all(color: AppColors.homeNavActive, width: 1.4),
          ),
          child: Text(
            'ADD',
            style: GoogleFonts.figtree(
              fontSize: r.sp(11),
              fontWeight: FontWeight.w800,
              color: AppColors.homeNavActive,
            ),
          ),
        ),
      ),
    );
  }
}
