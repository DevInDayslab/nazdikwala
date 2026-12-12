import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../products/presentation/product_navigation.dart';
import '../../data/home_feed_models.dart';
import 'home_card_image.dart';

/// Compact product tile for the "Trending on Gloxal" row.
class HomeTrendingCard extends StatelessWidget {
  const HomeTrendingCard({
    super.key,
    required this.item,
    this.cartQuantity = 0,
    this.onAdd,
    this.onIncrement,
    this.onDecrement,
  });

  final HomeProductItem item;
  final int cartQuantity;
  final VoidCallback? onAdd;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  static double width(AppResponsive r) => r.rw(100);
  static double imageHeight(AppResponsive r) => r.rw(76);
  static double height(AppResponsive r) => imageHeight(r) + r.rw(132);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final w = width(r);
    final radius = BorderRadius.circular(r.rw(16));
    final hasDiscount = item.discountPercent > 0;
    final hasRating = item.rating > 0;
    final badge = hasDiscount
        ? '-${item.discountPercent}%'
        : item.rating >= 4.5
        ? 'Top Rated'
        : null;

    return SizedBox(
      width: w,
      child: Material(
        color: AppColors.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: () => openProductDetail(context, item.id),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    HomeCardImage(
                      width: w,
                      height: imageHeight(r),
                      imageColor: item.imageColor,
                      placeholderIcon: item.placeholderIcon,
                      imageUrl: item.imageUrl,
                      borderRadius: BorderRadius.zero,
                    ),
                    if (badge != null)
                      Positioned(
                        top: r.rw(6),
                        right: r.rw(6),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.rw(7),
                            vertical: r.rw(2),
                          ),
                          decoration: const ShapeDecoration(
                            color: AppColors.brandOrange,
                            shape: StadiumBorder(),
                          ),
                          child: Text(
                            badge,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(10),
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      r.rw(8),
                      r.rw(8),
                      r.rw(8),
                      r.rw(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(11.5),
                            fontWeight: FontWeight.w600,
                            color: AppColors.navy,
                            height: 1.2,
                          ),
                        ),
                        if (hasRating) ...[
                          VGapPx(3),
                          Row(
                            children: [
                              Icon(
                                Icons.star_rounded,
                                size: r.sp(13),
                                color: AppColors.brandOrange,
                              ),
                              HGapPx(2),
                              Text(
                                item.rating.toStringAsFixed(1),
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(10.5),
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const Spacer(),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                item.salePrice,
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(14),
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                              if (hasDiscount) ...[
                                HGapPx(4),
                                Text(
                                  item.originalPrice,
                                  maxLines: 1,
                                  style: GoogleFonts.figtree(
                                    fontSize: r.sp(10),
                                    color: AppColors.textMuted,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        VGapPx(6),
                        _AddControl(
                          quantity: cartQuantity,
                          onAdd: onAdd,
                          onIncrement: onIncrement,
                          onDecrement: onDecrement,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddControl extends StatelessWidget {
  const _AddControl({
    required this.quantity,
    this.onAdd,
    this.onIncrement,
    this.onDecrement,
  });

  final int quantity;
  final VoidCallback? onAdd;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final height = r.rw(28);
    final textStyle = GoogleFonts.figtree(
      fontSize: r.sp(12),
      fontWeight: FontWeight.w700,
      color: quantity > 0 ? Colors.white : AppColors.navy,
    );

    if (quantity > 0) {
      return Container(
        height: height,
        decoration: const ShapeDecoration(
          color: AppColors.navy,
          shape: StadiumBorder(),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _StepButton(icon: LucideIcons.minus, onTap: onDecrement),
            Text('$quantity', style: textStyle),
            _StepButton(icon: LucideIcons.plus, onTap: onIncrement),
          ],
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: height,
      child: OutlinedButton(
        key: const Key('home-trending-add'),
        onPressed: onAdd,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.navy, width: 1.4),
          foregroundColor: AppColors.navy,
        ),
        child: Text('Add +', style: textStyle),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 18,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Icon(icon, size: context.r.sp(14), color: Colors.white),
      ),
    );
  }
}
