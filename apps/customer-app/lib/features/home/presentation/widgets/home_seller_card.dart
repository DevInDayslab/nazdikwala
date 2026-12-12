import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import 'home_card_image.dart';
import '../../../shops/presentation/shop_navigation.dart';

class HomeSellerCard extends StatelessWidget {
  const HomeSellerCard({super.key, required this.item, this.onTap});

  final HomeSellerItem item;
  final VoidCallback? onTap;

  static double cardHeight(AppResponsive r) => r.rh(176);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusLg);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTapDown: item.shopId == null
            ? null
            : (_) => prefetchShop(context, item.shopId!),
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: radius,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: r.rw(12),
                offset: Offset(0, r.rh(4)),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _SellerCover(item: item)),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.rw(10),
                    r.rh(8),
                    r.rw(10),
                    r.rh(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.2,
                          letterSpacing: -0.2,
                        ),
                      ),
                      VGapPx(4),
                      _SellerMeta(item: item),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SellerCover extends StatelessWidget {
  const _SellerCover({required this.item});

  final HomeSellerItem item;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageRadius = BorderRadius.vertical(top: Radius.circular(r.radiusLg));

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          fit: StackFit.expand,
          children: [
            HomeCardImage(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              imageColor: item.imageColor,
              placeholderIcon: item.placeholderIcon,
              imageUrl: item.imageUrl,
              borderRadius: imageRadius,
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: r.rh(48),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0x99000000)],
                  ),
                ),
              ),
            ),
            if (item.badgeLabel != null)
              Positioned(
                top: r.rh(8),
                left: r.rw(8),
                child: _CoverChip(
                  label: item.badgeLabel!,
                  background: Colors.black.withValues(alpha: 0.55),
                  foreground: Colors.white,
                ),
              ),
            Positioned(
              right: r.rw(8),
              bottom: r.rh(8),
              child: _RatingChip(rating: item.rating),
            ),
            if (item.offerLabel != null)
              Positioned(
                left: r.rw(8),
                bottom: r.rh(8),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth - r.rw(72),
                  ),
                  child: _CoverChip(
                    label: item.offerLabel!,
                    background: AppColors.success,
                    foreground: Colors.white,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CoverChip extends StatelessWidget {
  const _CoverChip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(8), vertical: r.rh(4)),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(r.radiusSm),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.figtree(
          fontSize: r.sp(9),
          fontWeight: FontWeight.w700,
          color: foreground,
          height: 1.1,
        ),
      ),
    );
  }
}

class _RatingChip extends StatelessWidget {
  const _RatingChip({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(6), vertical: r.rh(4)),
      decoration: BoxDecoration(
        color: AppColors.homeNavy.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(r.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.star_rounded,
            size: r.sp(12),
            color: const Color(0xFFFBBF24),
          ),
          HGapPx(3),
          Text(
            rating.toStringAsFixed(1),
            style: GoogleFonts.figtree(
              fontSize: r.sp(10),
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _SellerMeta extends StatelessWidget {
  const _SellerMeta({required this.item});

  final HomeSellerItem item;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final metaStyle = GoogleFonts.figtree(
      fontSize: r.sp(11),
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
      height: 1.2,
    );

    return Row(
      children: [
        Icon(
          LucideIcons.mapPin,
          size: r.sp(11),
          color: AppColors.homeNavActive,
        ),
        HGapPx(3),
        Text(item.distance, style: metaStyle),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: r.rw(5)),
          child: Text(
            '·',
            style: metaStyle.copyWith(color: AppColors.textMuted),
          ),
        ),
        Flexible(
          child: Text(
            item.category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: metaStyle,
          ),
        ),
      ],
    );
  }
}
