import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../home/presentation/widgets/home_card_image.dart';

/// Compact quick-commerce product tile, three across on a phone: square
/// picture, ADD on its lower edge, then price, offer, name and rating.
class ProductTile extends StatelessWidget {
  const ProductTile({
    super.key,
    required this.name,
    required this.price,
    required this.imageColor,
    required this.placeholderIcon,
    required this.onTap,
    this.imageUrl,
    this.originalPrice,
    this.offer,
    this.packLabel,
    this.rating = 0,
    this.showAdd = true,
    this.quantity = 0,
    this.onAdd,
    this.onIncrement,
    this.onDecrement,
    this.imageAction,
    this.imageBadge,
    this.ratingCount,
    this.note,
    this.tileWidth,
  });

  final String name;
  final String price;

  /// Struck through next to [price].
  final String? originalPrice;

  /// Discount line, such as "17% OFF".
  final String? offer;

  /// Pack size, such as "500 g".
  final String? packLabel;

  /// 0 hides the rating.
  final double rating;

  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final VoidCallback onTap;

  /// False for lists that cannot add to the cart.
  final bool showAdd;
  final int quantity;
  final VoidCallback? onAdd;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  /// Sits in the picture's top right corner, such as a wishlist heart.
  final Widget? imageAction;

  /// Sits in the picture's bottom left corner, such as a veg mark.
  final Widget? imageBadge;

  /// Shown after the rating, such as "1.2k".
  final String? ratingCount;

  /// Last line, such as delivery time and stock left.
  final String? note;

  /// For grids; lists use [width].
  final double? tileWidth;

  static double width(AppResponsive r) => r.rw(108);

  /// Height of a tile. The flags leave room for the optional lines.
  static double height(
    BuildContext context, {
    bool showAdd = true,
    bool offer = true,
    bool packLabel = false,
    bool rating = true,
    bool note = false,
    double? tileWidth,
  }) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    double line(double size) => scaler.scale(r.sp(size)) * 1.3;
    return (tileWidth ?? width(r)) +
        (showAdd ? r.rw(15) : 0) +
        r.rw(5) +
        line(14) +
        (offer ? line(10.5) : 0) +
        line(12) * 2 +
        (packLabel ? line(10.5) : 0) +
        (rating ? line(10.5) : 0) +
        (note ? line(10.5) : 0) +
        r.rw(6);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final side = tileWidth ?? width(r);
    final control = r.rw(30);
    final radius = BorderRadius.circular(r.rw(12));
    TextStyle small(Color color, [FontWeight weight = FontWeight.w500]) =>
        AppText.caption(
          context,
          color: color,
        ).copyWith(fontSize: r.sp(10.5), fontWeight: weight);

    return SizedBox(
      width: side,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: side,
              height: side + (showAdd ? control / 2 : 0),
              child: Stack(
                children: [
                  Container(
                    key: const Key('product-tile-frame'),
                    width: side,
                    height: side,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: radius,
                    ),
                    foregroundDecoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: imageUrl == null
                        ? const _NoPhoto()
                        : HomeCardImage(
                            width: side,
                            height: side,
                            imageColor: imageColor,
                            placeholderIcon: placeholderIcon,
                            imageUrl: imageUrl,
                            borderRadius: BorderRadius.zero,
                          ),
                  ),
                  if (imageAction != null)
                    Positioned(top: 0, right: 0, child: imageAction!),
                  if (imageBadge != null)
                    Positioned(
                      left: r.rw(6),
                      // Clear of the ADD button's half below the picture.
                      top: r.rw(6),
                      child: imageBadge!,
                    ),
                  if (showAdd)
                    Positioned(
                      right: r.rw(6),
                      bottom: 0,
                      child: _AddControl(
                        quantity: quantity,
                        height: control,
                        onAdd: onAdd,
                        onIncrement: onIncrement,
                        onDecrement: onDecrement,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: r.rw(5)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    price,
                    style: AppText.price(context).copyWith(fontSize: r.sp(14)),
                  ),
                  if (originalPrice != null) ...[
                    HGapPx(4),
                    Text(
                      originalPrice!,
                      style: small(
                        AppColors.textMuted,
                      ).copyWith(decoration: TextDecoration.lineThrough),
                    ),
                  ],
                ],
              ),
            ),
            if (offer != null)
              Text(
                offer!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: small(AppColors.searchBadgeOrange, FontWeight.w800),
              ),
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(context, color: AppColors.navy).copyWith(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            if (packLabel != null)
              Text(
                packLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: small(AppColors.textMuted),
              ),
            if (rating > 0)
              Row(
                children: [
                  Icon(
                    Icons.star_rounded,
                    size: r.sp(12),
                    color: AppColors.success,
                  ),
                  HGapPx(2),
                  Flexible(
                    child: Text(
                      ratingCount == null
                          ? rating.toStringAsFixed(1)
                          : '${rating.toStringAsFixed(1)} ($ratingCount)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: small(AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            if (note != null)
              Text(
                note!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: small(AppColors.textMuted),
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
    final art = r.rw(56);
    return Container(
      key: const Key('product-tile-no-photo'),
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
          VGapPx(2),
          Text(
            'Photo coming soon',
            textScaler: TextScaler.noScaling,
            style: AppText.caption(
              context,
              color: AppColors.textMuted,
            ).copyWith(fontSize: r.sp(9)),
          ),
        ],
      ),
    );
  }
}

/// ADD, or the − 1 + stepper once the product is in the cart. Both are white
/// with an orange outline so they stay quieter than the picture.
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
    const color = AppColors.searchBadgeOrange;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(r.rw(9)),
      side: const BorderSide(color: color, width: 1.2),
    );
    final style = AppText.label(
      context,
      color: color,
    ).copyWith(fontWeight: FontWeight.w800);

    if (quantity > 0) {
      return SizedBox(
        width: r.rw(76),
        height: height,
        child: Material(
          key: const Key('product-tile-stepper'),
          color: AppColors.surface,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              _StepButton(
                icon: LucideIcons.minus,
                label: 'Remove one',
                onTap: onDecrement,
              ),
              Text(
                quantity > 99 ? '99+' : '$quantity',
                textScaler: TextScaler.noScaling,
                style: style,
              ),
              _StepButton(
                icon: LucideIcons.plus,
                label: 'Add one',
                onTap: onIncrement,
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      width: r.rw(64),
      height: height,
      child: OutlinedButton(
        key: const Key('product-tile-add'),
        onPressed: onAdd,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: AppColors.surface,
          disabledBackgroundColor: AppColors.surface,
          foregroundColor: color,
          shape: shape,
          side: const BorderSide(color: color, width: 1.2),
        ),
        child: Text('ADD', textScaler: TextScaler.noScaling, style: style),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: double.infinity,
            child: Icon(
              icon,
              size: context.r.sp(14),
              color: AppColors.searchBadgeOrange,
            ),
          ),
        ),
      ),
    );
  }
}
