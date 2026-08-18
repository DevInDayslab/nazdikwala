import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import 'home_card_image.dart';
import '../../../products/presentation/product_navigation.dart';

class HomeProductCard extends StatelessWidget {
  const HomeProductCard({super.key, required this.item});

  final HomeProductItem item;

  static double tileWidth(AppResponsive r) => r.rw(118);

  static double tileHeight(AppResponsive r) {
    final imageCardHeight = tileWidth(r) * 1.18;
    return imageCardHeight + r.rh(28);
  }

  static double tileHeightForWidth(double width, AppResponsive r) {
    return width * 1.18 + r.rh(28);
  }

  static double gridHeight(AppResponsive r) => tileHeight(r) * 2 + r.rh(14);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = r.rw(26);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => openProductDetail(context, item.id),
        borderRadius: BorderRadius.circular(radius),
        child: Column(
          children: [
            Expanded(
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
                  child: Column(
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
                              return HomeCardImage(
                                width: constraints.maxWidth,
                                height: constraints.maxHeight,
                                imageColor: item.imageColor,
                                placeholderIcon: item.placeholderIcon,
                                imageUrl: item.imageUrl,
                                borderRadius: BorderRadius.circular(r.rw(16)),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            VGapPx(6),
            _PriceRow(
              originalPrice: item.originalPrice,
              salePrice: item.salePrice,
            ),
          ],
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
