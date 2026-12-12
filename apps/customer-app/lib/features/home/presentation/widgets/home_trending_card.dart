import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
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

  static double width(AppResponsive r) => r.rw(136);

  /// Picture, half of the ADD button, then up to five lines of text.
  static double height(BuildContext context) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    double line(double size) => scaler.scale(r.sp(size)) * 1.25;
    return width(r) +
        r.rw(15) +
        r.rw(6) +
        line(16) +
        line(12) +
        line(13) * 2 +
        line(12) +
        r.rw(10);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final w = width(r);
    final control = r.rw(30);
    final hasDiscount = item.discountPercent > 0;
    final hasRating = item.rating > 0;

    return SizedBox(
      width: w,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openProductDetail(context, item.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: w,
              height: w + control / 2,
              child: Stack(
                children: [
                  HomeCardImage(
                    width: w,
                    height: w,
                    imageColor: item.imageColor,
                    placeholderIcon: item.placeholderIcon,
                    imageUrl: item.imageUrl,
                    borderRadius: BorderRadius.circular(r.rw(12)),
                  ),
                  Positioned(
                    right: r.rw(6),
                    bottom: 0,
                    child: _AddControl(
                      quantity: cartQuantity,
                      height: control,
                      onAdd: onAdd,
                      onIncrement: onIncrement,
                      onDecrement: onDecrement,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: r.rw(6)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(item.salePrice, style: AppText.price(context)),
                  if (hasDiscount) ...[
                    HGapPx(4),
                    Text(
                      item.originalPrice,
                      style: AppText.caption(
                        context,
                        color: AppColors.textMuted,
                      ).copyWith(decoration: TextDecoration.lineThrough),
                    ),
                  ],
                ],
              ),
            ),
            if (hasDiscount)
              Text(
                '${item.discountPercent}% OFF',
                style: AppText.caption(
                  context,
                  color: AppColors.brandOrange,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                context,
                color: AppColors.navy,
              ).copyWith(fontSize: r.sp(13), height: 1.25),
            ),
            if (hasRating)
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
                    style: AppText.caption(context),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _AddControl extends StatelessWidget {
  const _AddControl({
    required this.quantity,
    required this.height,
    this.onAdd,
    this.onIncrement,
    this.onDecrement,
  });

  final int quantity;
  final double height;
  final VoidCallback? onAdd;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(10));

    if (quantity > 0) {
      return Container(
        width: r.rw(88),
        height: height,
        decoration: BoxDecoration(color: AppColors.navy, borderRadius: radius),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _StepButton(icon: LucideIcons.minus, onTap: onDecrement),
            Text(
              '$quantity',
              style: AppText.label(context, color: Colors.white),
            ),
            _StepButton(icon: LucideIcons.plus, onTap: onIncrement),
          ],
        ),
      );
    }

    return SizedBox(
      width: r.rw(68),
      height: height,
      child: OutlinedButton(
        key: const Key('home-trending-add'),
        onPressed: onAdd,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: AppColors.surface,
          disabledBackgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: radius),
          side: const BorderSide(color: AppColors.navy, width: 1.2),
          foregroundColor: AppColors.navy,
        ),
        child: Text(
          'ADD',
          style: AppText.label(context, color: AppColors.navy),
        ),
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
