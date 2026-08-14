import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import 'home_card_image.dart';

class HomeProductCard extends StatelessWidget {
  const HomeProductCard({
    super.key,
    required this.item,
    required this.width,
    required this.height,
  });

  final HomeProductItem item;
  final double width;
  final double height;

  static double listHeight(AppResponsive r) => r.rh(172);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final footerHeight = r.rh(54);

    return SizedBox(
      width: width,
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return HomeCardImage(
                  width: width,
                  height: constraints.maxHeight,
                  imageColor: item.imageColor,
                  placeholderIcon: item.placeholderIcon,
                  imageUrl: item.imageUrl,
                  badge: _DiscountBadge(percent: item.discountPercent),
                );
              },
            ),
          ),
          SizedBox(
            height: footerHeight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.1,
                  ),
                ),
                VGapPx(2),
                Text(
                  item.originalPrice,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(10),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: AppColors.textMuted,
                    height: 1.1,
                  ),
                ),
                Text(
                  item.salePrice,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscountBadge extends StatelessWidget {
  const _DiscountBadge({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(6),
        vertical: r.rh(3),
      ),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(r.radiusSm),
      ),
      child: Text(
        '-$percent%',
        style: GoogleFonts.inter(
          fontSize: r.sp(9),
          fontWeight: FontWeight.w700,
          color: AppColors.error,
        ),
      ),
    );
  }
}
