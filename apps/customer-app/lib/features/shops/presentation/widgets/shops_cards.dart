import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/shops_models.dart';
import '../shop_navigation.dart';

class SponsoredShopCard extends StatelessWidget {
  const SponsoredShopCard({
    super.key,
    required this.shop,
    this.onTap,
  });

  final ShopItem shop;
  final VoidCallback? onTap;

  static double listHeight(AppResponsive r) => r.rh(178);

  void _handleTap(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }
    openShopDetail(context, shop.id);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final width = r.rw(210);
    final hasOffer = shop.offer != null;
    final footerHeight = r.rh(hasOffer ? 42 : 24);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxHeight = constraints.maxHeight;
        final imageHeight = maxHeight.isFinite
            ? (maxHeight - footerHeight).clamp(r.rh(96), r.rh(118))
            : r.rh(118);

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _handleTap(context),
            borderRadius: BorderRadius.circular(r.radiusLg),
            child: SizedBox(
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    children: [
                      HomeCardImage(
                        width: width,
                        height: imageHeight,
                        imageColor: shop.imageColor,
                        placeholderIcon: shop.placeholderIcon,
                        imageUrl: shop.imageUrl,
                        borderRadius: BorderRadius.circular(r.radiusLg),
                      ),
                      Positioned(
                        top: r.rh(8),
                        left: r.rw(8),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.rw(8),
                            vertical: r.rh(3),
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.homeNavActive,
                            borderRadius: BorderRadius.circular(r.radiusSm),
                          ),
                          child: Text(
                            'Sponsored',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(9),
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  VGapPx(6),
                  Text(
                    shop.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  if (hasOffer) ...[
                    VGapPx(2),
                    Text(
                      shop.offer!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w600,
                        color: AppColors.promoGreen,
                        height: 1.2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class TopRatedShopCard extends StatelessWidget {
  const TopRatedShopCard({
    super.key,
    required this.shop,
    this.onTap,
  });

  final ShopItem shop;
  final VoidCallback? onTap;

  static double listHeight(AppResponsive r) => r.rh(148);

  void _handleTap(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }
    openShopDetail(context, shop.id);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final width = r.rw(118);
    final footerHeight = r.rh(38);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxHeight = constraints.maxHeight;
        final imageSize = maxHeight.isFinite
            ? (maxHeight - footerHeight).clamp(r.rw(80), r.rw(92))
            : r.rw(92);

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _handleTap(context),
            borderRadius: BorderRadius.circular(r.radiusMd),
            child: SizedBox(
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  HomeCardImage(
                    width: imageSize,
                    height: imageSize,
                    imageColor: shop.imageColor,
                    placeholderIcon: shop.placeholderIcon,
                    imageUrl: shop.imageUrl,
                    borderRadius: BorderRadius.circular(r.radiusMd),
                  ),
                  VGapPx(6),
                  Text(
                    shop.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    '● Open · ${shop.distance}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.promoGreen,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class ShopListCard extends StatelessWidget {
  const ShopListCard({
    super.key,
    required this.shop,
    this.onTap,
  });

  final ShopItem shop;
  final VoidCallback? onTap;

  void _handleTap(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }
    openShopDetail(context, shop.id);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(72);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _handleTap(context),
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Container(
          margin: r.screenPadding.copyWith(top: 0, bottom: 0),
          padding: EdgeInsets.all(r.rw(10)),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: r.rw(6),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeCardImage(
                width: imageSize,
                height: imageSize,
                imageColor: shop.imageColor,
                placeholderIcon: shop.placeholderIcon,
                imageUrl: shop.imageUrl,
                borderRadius: BorderRadius.circular(r.radiusMd),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shop.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      '${shop.category} · ${shop.rating}★ (${shop.reviewCount}) · ${shop.distance}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textMuted,
                        height: 1.3,
                      ),
                    ),
                    if (shop.offer != null) ...[
                      VGapPx(6),
                      Text(
                        shop.offer!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w700,
                          color: AppColors.promoGreen,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
