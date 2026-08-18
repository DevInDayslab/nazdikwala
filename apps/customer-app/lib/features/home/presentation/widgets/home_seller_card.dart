import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import 'home_card_image.dart';

class HomeSellerCard extends StatelessWidget {
  const HomeSellerCard({
    super.key,
    required this.item,
    required this.width,
    this.onTap,
  });

  final HomeSellerItem item;
  final double width;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageHeight = r.rh(96);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Ink(
          width: width,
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
              ClipRRect(
                borderRadius: BorderRadius.circular(r.radiusMd),
                child: HomeCardImage(
                  width: width - r.rw(16),
                  height: imageHeight,
                  imageColor: item.imageColor,
                  placeholderIcon: item.placeholderIcon,
                  imageUrl: item.imageUrl,
                  badge: _RatingBadge(rating: item.rating),
                ),
              ),
              VGapPx(8),
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              VGapPx(3),
              Text(
                '${item.category} · ${item.distance}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingBadge extends StatelessWidget {
  const _RatingBadge({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(7),
        vertical: r.rh(4),
      ),
      decoration: BoxDecoration(
        color: AppColors.promoGreen,
        borderRadius: BorderRadius.circular(r.radiusSm),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: r.rw(4),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Text(
        '${rating.toStringAsFixed(1)} ★',
        style: GoogleFonts.inter(
          fontSize: r.sp(10),
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}
