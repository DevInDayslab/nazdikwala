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
  });

  final HomeSellerItem item;
  final double width;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageHeight = r.rh(96);

    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeCardImage(
            width: width,
            height: imageHeight,
            imageColor: item.imageColor,
            placeholderIcon: item.placeholderIcon,
            imageUrl: item.imageUrl,
            badge: _RatingBadge(rating: item.rating),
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
          VGapPx(2),
          Text(
            '${item.category} · ${item.distance}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: r.sp(11),
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
          ),
        ],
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
        horizontal: r.rw(6),
        vertical: r.rh(3),
      ),
      decoration: BoxDecoration(
        color: AppColors.promoGreen,
        borderRadius: BorderRadius.circular(r.radiusSm),
      ),
      child: Text(
        '${rating.toStringAsFixed(1)} ★',
        style: GoogleFonts.inter(
          fontSize: r.sp(9),
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
