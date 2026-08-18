import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/shops_models.dart';
import '../../../products/presentation/product_navigation.dart';

class ShopDetailHighlights extends StatelessWidget {
  const ShopDetailHighlights({
    super.key,
    required this.highlights,
  });

  final List<ShopHighlight> highlights;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(68);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: r.screenPadding.copyWith(top: 0, bottom: 0),
          child: Text(
            'Highlights',
            style: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        VGapPx(12),
        SizedBox(
          height: size + r.rh(28),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            itemCount: highlights.length,
            separatorBuilder: (_, _) => HGapPx(16),
            itemBuilder: (context, index) {
              final item = highlights[index];
              return SizedBox(
                width: size,
                child: Column(
                  children: [
                    Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.brandOrange.withValues(alpha: 0.5),
                          width: 2,
                        ),
                      ),
                      padding: EdgeInsets.all(r.rw(3)),
                      child: ClipOval(
                        child: item.imageUrl != null
                            ? Image.network(
                                item.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _HighlightPlaceholder(item: item),
                              )
                            : _HighlightPlaceholder(item: item),
                      ),
                    ),
                    VGapPx(6),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _HighlightPlaceholder extends StatelessWidget {
  const _HighlightPlaceholder({required this.item});

  final ShopHighlight item;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return ColoredBox(
      color: item.imageColor,
      child: item.placeholderIcon != null
          ? Icon(
              item.placeholderIcon,
              size: r.sp(22),
              color: Colors.white.withValues(alpha: 0.9),
            )
          : null,
    );
  }
}

class ShopDetailProductsSection extends StatelessWidget {
  const ShopDetailProductsSection({
    super.key,
    required this.products,
    this.showTitle = true,
  });

  final List<ShopProductPreview> products;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle) ...[
          Padding(
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            child: Text(
              'Products',
              style: GoogleFonts.inter(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          VGapPx(12),
        ],
        Padding(
          padding: r.screenPadding.copyWith(top: 0, bottom: 0),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final spacing = r.rw(12);
              final cardWidth = (constraints.maxWidth - spacing) / 2;

              return Wrap(
                spacing: spacing,
                runSpacing: r.rh(12),
                children: products.map((product) {
                  return ShopDetailProductCard(
                    product: product,
                    width: cardWidth,
                  );
                }).toList(),
              );
            },
          ),
        ),
      ],
    );
  }
}

class ShopDetailProductCard extends StatelessWidget {
  const ShopDetailProductCard({
    super.key,
    required this.product,
    required this.width,
  });

  final ShopProductPreview product;
  final double width;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageHeight = r.rh(118);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => openProductDetail(context, product.id),
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeCardImage(
                width: width,
                height: imageHeight,
                imageColor: product.imageColor,
                placeholderIcon: product.placeholderIcon,
                imageUrl: product.imageUrl,
                borderRadius: BorderRadius.circular(r.radiusLg),
              ),
              VGapPx(8),
              Text(
                product.name,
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
                product.price,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShopDetailAboutSection extends StatelessWidget {
  const ShopDetailAboutSection({
    super.key,
    required this.about,
  });

  final String about;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Text(
        about,
        style: GoogleFonts.inter(
          fontSize: r.sp(13),
          fontWeight: FontWeight.w400,
          color: AppColors.textSecondary,
          height: 1.5,
        ),
      ),
    );
  }
}

class ShopDetailReviewsSection extends StatelessWidget {
  const ShopDetailReviewsSection({
    super.key,
    required this.shop,
  });

  final ShopItem shop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        children: [
          Icon(
            Icons.star_rounded,
            size: r.sp(40),
            color: AppColors.warning,
          ),
          VGapPx(8),
          Text(
            shop.rating?.toStringAsFixed(1) ?? '—',
            style: GoogleFonts.inter(
              fontSize: r.sp(28),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(4),
          Text(
            '${shop.reviewCount ?? '0'} reviews',
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          VGapPx(16),
          Text(
            'Reviews will appear here once customers start rating this shop.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
