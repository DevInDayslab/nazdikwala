import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import 'home_card_image.dart';
import '../../../products/presentation/product_navigation.dart';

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

  static double listHeight(AppResponsive r) => r.rh(196);

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => openProductDetail(context, item.id),
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Ink(
          width: width,
          height: height,
          padding: EdgeInsets.all(r.rw(8)),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: r.rw(10),
                offset: Offset(0, r.rh(3)),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(r.radiusMd),
                      child: HomeCardImage(
                        width: width - r.rw(16),
                        height: constraints.maxHeight,
                        imageColor: item.imageColor,
                        placeholderIcon: item.placeholderIcon,
                        imageUrl: item.imageUrl,
                        badge: _DiscountBadge(percent: item.discountPercent),
                      ),
                    );
                  },
                ),
              ),
              VGapPx(6),
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.1,
                ),
              ),
              VGapPx(2),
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
              Text(
                item.originalPrice,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(9),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                  height: 1.1,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
          ),
        ),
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
        horizontal: r.rw(7),
        vertical: r.rh(4),
      ),
      decoration: BoxDecoration(
        color: AppColors.error,
        borderRadius: BorderRadius.circular(r.radiusSm),
        boxShadow: [
          BoxShadow(
            color: AppColors.error.withValues(alpha: 0.3),
            blurRadius: r.rw(4),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Text(
        '-$percent%',
        style: GoogleFonts.inter(
          fontSize: r.sp(10),
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}
