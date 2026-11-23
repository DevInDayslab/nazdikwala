import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import 'home_card_image.dart';
import '../../../products/presentation/product_navigation.dart';

class HomeProductCard extends StatelessWidget {
  const HomeProductCard({
    super.key,
    required this.item,
    this.enableQuickAdd = false,
    this.cartQuantity = 0,
    this.onAdd,
    this.onIncrement,
    this.onDecrement,
  });

  final HomeProductItem item;
  final bool enableQuickAdd;
  final int cartQuantity;
  final VoidCallback? onAdd;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  static double tileWidth(AppResponsive r) => r.rw(118);

  static double tileHeight(AppResponsive r) {
    final imageCardHeight = tileWidth(r) * 1.18;
    return imageCardHeight + r.rh(28);
  }

  static double tileHeightForWidth(double width, AppResponsive r) {
    return width * 1.18 + r.rh(28);
  }

  static double gridHeight(AppResponsive r) => tileHeight(r) * 2 + r.rh(14);

  static int gridCrossAxisCount(int itemCount) => itemCount == 1 ? 1 : 2;

  static double gridHeightForItemCount(AppResponsive r, int itemCount) {
    if (itemCount <= 0) {
      return 0;
    }
    if (itemCount == 1) {
      return tileHeight(r);
    }
    return gridHeight(r);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = r.rw(26);

    void openDetail() => openProductDetail(context, item.id);

    return Column(
      children: [
        Expanded(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: openDetail,
              borderRadius: BorderRadius.circular(radius),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFFFFF), Color(0xFFF3F0FF)],
                  ),
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: r.rw(10),
                      offset: Offset(0, r.rh(3)),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: Stack(
                    children: [
                      Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              r.rw(8),
                              r.rh(8),
                              r.rw(8),
                              r.rh(4),
                            ),
                            child: Text(
                              item.cardLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: r.sp(9),
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                height: 1.1,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                r.rw(8),
                                0,
                                r.rw(8),
                                r.rh(10),
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  return Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      HomeCardImage(
                                        width: constraints.maxWidth,
                                        height: constraints.maxHeight,
                                        imageColor: item.imageColor,
                                        placeholderIcon: item.placeholderIcon,
                                        imageUrl: item.imageUrl,
                                        borderRadius:
                                            BorderRadius.circular(r.rw(16)),
                                      ),
                                      if (enableQuickAdd && onAdd != null)
                                        Positioned(
                                          top: -r.rh(2),
                                          right: -r.rw(2),
                                          child: _OverlayQuickAdd(
                                            quantity: cartQuantity,
                                            onAdd: onAdd!,
                                            onIncrement: onIncrement,
                                            onDecrement: onDecrement,
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        VGapPx(6),
        GestureDetector(
          onTap: openDetail,
          behavior: HitTestBehavior.opaque,
          child: _PriceRow(
            originalPrice: item.originalPrice,
            salePrice: item.salePrice,
          ),
        ),
      ],
    );
  }
}

class _OverlayQuickAdd extends StatelessWidget {
  const _OverlayQuickAdd({
    required this.quantity,
    required this.onAdd,
    this.onIncrement,
    this.onDecrement,
  });

  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final accent = AppColors.homeNavActive;

    if (quantity <= 0) {
      return Material(
        color: Colors.white,
        elevation: 2,
        shadowColor: Colors.black26,
        shape: CircleBorder(side: BorderSide(color: accent, width: 1.5)),
        child: InkWell(
          onTap: onAdd,
          customBorder: const CircleBorder(),
          child: Padding(
            padding: EdgeInsets.all(r.rw(5)),
            child: Icon(LucideIcons.plus, size: r.sp(15), color: accent),
          ),
        ),
      );
    }

    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black26,
      shape: StadiumBorder(side: BorderSide(color: accent, width: 1.5)),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: r.rw(2)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepperTap(
              icon: LucideIcons.minus,
              color: accent,
              onTap: onDecrement,
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
              child: Text(
                quantity > 99 ? '99+' : '$quantity',
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w800,
                  color: accent,
                  height: 1,
                ),
              ),
            ),
            _StepperTap(
              icon: LucideIcons.plus,
              color: accent,
              onTap: onIncrement,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperTap extends StatelessWidget {
  const _StepperTap({
    required this.icon,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(5),
            vertical: r.rh(5),
          ),
          child: Icon(icon, size: r.sp(14), color: color),
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.originalPrice, required this.salePrice});

  final String originalPrice;
  final String salePrice;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      height: r.rh(22),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (originalPrice != salePrice) ...[
              Text(
                originalPrice,
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                  height: 1,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: AppColors.textMuted,
                ),
              ),
              HGapPx(5),
            ],
            Text(
              salePrice,
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w800,
                color: AppColors.homeNavActive,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
