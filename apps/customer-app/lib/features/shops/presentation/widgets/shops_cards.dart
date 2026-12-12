import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/shops_models.dart';
import '../shop_navigation.dart';

class SponsoredShopCard extends StatelessWidget {
  const SponsoredShopCard({super.key, required this.shop, this.onTap});

  final ShopItem shop;
  final VoidCallback? onTap;

  static double imageHeight(AppResponsive r) => r.rw(118);

  static double listHeight(AppResponsive r) => imageHeight(r) + r.rh(56);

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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTapDown: (_) => prefetchShop(context, shop.id),
        onTap: () => _handleTap(context),
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: SizedBox(
          width: width,
          height: listHeight(r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  HomeCardImage(
                    width: width,
                    height: imageHeight(r),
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
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(9),
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: r.rh(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shop.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.2,
                        ),
                      ),
                      if (hasOffer) ...[
                        VGapPx(4),
                        Text(
                          shop.offer!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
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
            ],
          ),
        ),
      ),
    );
  }
}

class TopRatedShopCard extends StatelessWidget {
  const TopRatedShopCard({super.key, required this.shop, this.onTap});

  final ShopItem shop;
  final VoidCallback? onTap;

  /// Square shop-panel ratio. Vendor onboarding crops storefront photos to this
  /// (`ShopPanelImage.aspectRatio` in vendor-app) so listings link cleanly.
  static const double imageAspectRatio = 1;

  static double imageSize(AppResponsive r) => r.rw(118);

  static double listHeight(AppResponsive r) => imageSize(r) + r.rh(48);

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
    final width = imageSize(r);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTapDown: (_) => prefetchShop(context, shop.id),
        onTap: () => _handleTap(context),
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: SizedBox(
          width: width,
          height: listHeight(r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeCardImage(
                width: width,
                height: width / imageAspectRatio,
                imageColor: shop.imageColor,
                placeholderIcon: shop.placeholderIcon,
                imageUrl: shop.imageUrl,
                borderRadius: BorderRadius.circular(r.radiusMd),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: r.rh(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shop.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.2,
                        ),
                      ),
                      VGapPx(4),
                      Text(
                        '● Open · ${shop.distance}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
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
            ],
          ),
        ),
      ),
    );
  }
}

class ShopListCard extends StatelessWidget {
  const ShopListCard({super.key, required this.shop, this.onTap});

  final ShopItem shop;
  final VoidCallback? onTap;

  static double cardHeight(AppResponsive r) => r.rh(212);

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
    final radius = BorderRadius.circular(r.radiusLg);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTapDown: (_) => prefetchShop(context, shop.id),
        onTap: () => _handleTap(context),
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: radius,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: r.rw(6),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: SizedBox(
            height: cardHeight(r),
            child: ClipRRect(
              borderRadius: radius,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return HomeCardImage(
                          width: constraints.maxWidth,
                          height: constraints.maxHeight,
                          imageColor: shop.imageColor,
                          placeholderIcon: shop.placeholderIcon,
                          imageUrl: shop.imageUrl,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(r.radiusLg),
                          ),
                        );
                      },
                    ),
                  ),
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
                          shop.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(13),
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                        VGapPx(4),
                        Text(
                          '${shop.category ?? 'Local shop'} · ${shop.rating}★ (${shop.reviewCount}) · ${shop.distance ?? 'Nearby'}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(11),
                            fontWeight: FontWeight.w400,
                            color: AppColors.textMuted,
                            height: 1.35,
                          ),
                        ),
                        if (shop.offer != null) ...[
                          VGapPx(6),
                          Text(
                            shop.offer!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(12),
                              fontWeight: FontWeight.w700,
                              color: AppColors.promoGreen,
                              height: 1.2,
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
        ),
      ),
    );
  }
}
