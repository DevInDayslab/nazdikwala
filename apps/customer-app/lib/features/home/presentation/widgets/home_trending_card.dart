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

  static double width(AppResponsive r) => r.rw(156);

  /// Framed picture, half of the ADD button, price, discount, name, rating.
  /// [rated] leaves room for the rating line.
  static double height(BuildContext context, {bool rated = true}) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    double line(double size) => scaler.scale(r.sp(size)) * 1.3;
    return width(r) +
        r.rw(17) +
        r.rw(6) +
        line(16) +
        line(12) +
        line(14) * 2 +
        (rated ? line(12) : 0) +
        r.rw(6);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final side = width(r);
    final control = r.rw(34);
    final inset = r.rw(8);
    final hasDiscount = item.discountPercent > 0;

    return SizedBox(
      width: side,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openProductDetail(context, item.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: side,
              height: side + control / 2,
              child: Stack(
                children: [
                  Container(
                    key: const Key('home-trending-frame'),
                    width: side,
                    height: side,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(r.rw(16)),
                    ),
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(r.rw(16)),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: item.imageUrl == null
                        ? const _NoPhoto()
                        : HomeCardImage(
                            width: side,
                            height: side,
                            imageColor: item.imageColor,
                            placeholderIcon: item.placeholderIcon,
                            imageUrl: item.imageUrl,
                            borderRadius: BorderRadius.zero,
                          ),
                  ),
                  Positioned(
                    right: inset,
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
                    HGapPx(6),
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
                  color: AppColors.searchBadgeOrange,
                ).copyWith(fontWeight: FontWeight.w800),
              ),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                context,
                color: AppColors.navy,
              ).copyWith(fontWeight: FontWeight.w600, height: 1.25),
            ),
            if (item.rating > 0)
              Row(
                children: [
                  Icon(
                    Icons.star_rounded,
                    size: r.sp(14),
                    color: AppColors.success,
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

/// Shown until a product has a photo: a parcel on a soft warm wash.
class _NoPhoto extends StatelessWidget {
  const _NoPhoto();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final art = r.rw(82);
    return Container(
      key: const Key('home-trending-no-photo'),
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          radius: 0.8,
          colors: [Color(0xFFFFF7ED), Color(0xFFF3F4F8)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/home/icons3d/parcel-box.png',
            width: art,
            height: art,
            cacheWidth: cachePx(art, MediaQuery.devicePixelRatioOf(context)),
          ),
          VGapPx(6),
          Text(
            'Photo coming soon',
            textScaler: TextScaler.noScaling,
            style: AppText.caption(
              context,
              color: AppColors.textMuted,
            ).copyWith(fontSize: r.sp(10)),
          ),
        ],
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
        decoration: BoxDecoration(
          color: AppColors.searchBadgeOrange,
          borderRadius: radius,
        ),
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
      width: r.rw(72),
      height: height,
      child: OutlinedButton(
        key: const Key('home-trending-add'),
        onPressed: onAdd,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: const Color(0xFFFFF7ED),
          disabledBackgroundColor: const Color(0xFFFFF7ED),
          shape: RoundedRectangleBorder(borderRadius: radius),
          side: const BorderSide(
            color: AppColors.searchBadgeOrange,
            width: 1.2,
          ),
          foregroundColor: AppColors.searchBadgeOrange,
        ),
        child: Text(
          'ADD',
          style: AppText.label(context, color: AppColors.searchBadgeOrange),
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
