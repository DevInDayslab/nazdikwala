import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../products/data/product_models.dart';
import '../../../products/data/products_mock_data.dart';
import '../../data/profile_models.dart';

const _addGreen = Color(0xFF0F8A3C);
const _imageBg = Color(0xFFF3F4F6);
const _promoBlue = Color(0xFF2563EB);
const _toastBg = Color(0xE61A1A2E);

ProductDetail resolveWishlistProduct(WishlistItem item) {
  return ProductsMockData.tryDetailFor(item.productId) ??
      item.toProductDetail();
}

void showWishlistSavedToast(BuildContext context) {
  final r = context.r;
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        duration: const Duration(seconds: 3),
        margin: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), r.rh(16)),
        content: WishlistSavedToast(
          onSeeAll: () {
            messenger.hideCurrentSnackBar();
            final router = GoRouter.maybeOf(context);
            if (router != null) {
              router.push(AppRoutes.profileWishlist);
            }
          },
        ),
      ),
    );
}

class WishlistSavedToast extends StatelessWidget {
  const WishlistSavedToast({super.key, required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(10), r.rw(6), r.rh(10)),
      decoration: BoxDecoration(
        color: _toastBg,
        borderRadius: BorderRadius.circular(r.rw(28)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: r.rw(28),
            height: r.rw(28),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.favorite_rounded,
                  size: r.sp(22),
                  color: AppColors.error,
                ),
                Positioned(
                  right: -r.rw(1),
                  bottom: -r.rh(1),
                  child: Container(
                    width: r.rw(12),
                    height: r.rw(12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: r.sp(9),
                      color: _addGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
          HGapPx(10),
          Expanded(
            child: Text(
              'Saved to wishlist',
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(
              foregroundColor: _addGreen,
              padding: EdgeInsets.symmetric(horizontal: r.rw(10)),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'See all items',
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: _addGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WishlistProductCard extends StatelessWidget {
  const WishlistProductCard({
    super.key,
    required this.item,
    required this.quantity,
    required this.onOpen,
    required this.onRemove,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
  });

  final WishlistItem item;
  final int quantity;
  final VoidCallback onOpen;
  final VoidCallback onRemove;
  final VoidCallback onAdd;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: _imageBg,
                        borderRadius: BorderRadius.circular(r.radiusMd),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(r.rw(6)),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return HomeCardImage(
                              width: constraints.maxWidth,
                              height: constraints.maxHeight,
                              imageColor: item.imageColor,
                              placeholderIcon: item.placeholderIcon,
                              imageUrl: item.imageUrl,
                              borderRadius: BorderRadius.circular(r.radiusSm),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: r.rh(6),
                    right: r.rw(6),
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: onRemove,
                        customBorder: const CircleBorder(),
                        child: Padding(
                          padding: EdgeInsets.all(r.rw(5)),
                          child: Icon(
                            Icons.favorite_rounded,
                            size: r.sp(14),
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            VGapPx(8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.quantityLabel ?? '1 unit',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                quantity > 0
                    ? _QtyStepper(
                        quantity: quantity,
                        onDecrement: onDecrement,
                        onIncrement: onIncrement,
                      )
                    : _AddButton(onTap: onAdd),
              ],
            ),
            VGapPx(6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Text(
                    item.displaySalePrice,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (item.hasDiscount) ...[
                    HGapPx(6),
                    Text(
                      item.displayMrp,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (item.hasDiscount) ...[
              VGapPx(2),
              Text(
                '${item.discountPercent}% OFF on MRP',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w600,
                  color: _promoBlue,
                ),
              ),
            ],
            VGapPx(4),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.25,
              ),
            ),
            VGapPx(2),
            Text(
              item.storeName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.figtree(
                fontSize: r.sp(11),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.radiusSm),
        side: const BorderSide(color: _addGreen, width: 1.4),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusSm),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(5),
          ),
          child: Text(
            'ADD',
            style: GoogleFonts.figtree(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w800,
              color: _addGreen,
            ),
          ),
        ),
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      decoration: BoxDecoration(
        color: _addGreen,
        borderRadius: BorderRadius.circular(r.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperIcon(icon: LucideIcons.minus, onTap: onDecrement),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: r.rw(6)),
            child: Text(
              '$quantity',
              style: GoogleFonts.figtree(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          _StepperIcon(icon: LucideIcons.plus, onTap: onIncrement),
        ],
      ),
    );
  }
}

class _StepperIcon extends StatelessWidget {
  const _StepperIcon({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(r.rw(6)),
        child: Icon(icon, size: r.sp(12), color: Colors.white),
      ),
    );
  }
}
