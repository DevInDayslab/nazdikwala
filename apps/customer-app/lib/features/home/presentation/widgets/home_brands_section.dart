import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../data/home_feed_models.dart';
import 'home_card_image.dart';
import 'home_section_header.dart';
import '../../../../core/network/api_url_resolver.dart';

/// Horizontal row of round brand logos. Tapping a brand searches for it.
class HomeBrandsSection extends StatelessWidget {
  const HomeBrandsSection({
    super.key,
    required this.brands,
    required this.onBrandTap,
  });

  final List<HomeBrand> brands;
  final ValueChanged<String> onBrandTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    if (brands.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          icon: LucideIcons.tag,
          title: 'Shop by Brands',
          // One row here; the rest are on the Brands page.
          onSeeAll: brands.length > 4
              ? () => context.push(AppRoutes.brands)
              : null,
        ),
        VGapPx(12),
        Padding(
          padding: r.homePadding,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final gap = r.rw(10);
              final tile = (constraints.maxWidth - gap * 3) / 4;
              return Wrap(
                spacing: gap,
                runSpacing: r.rw(14),
                children: [
                  for (final brand in brands.take(4))
                    BrandChip(
                      brand: brand,
                      width: tile,
                      onTap: () => onBrandTap(brand.name),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class BrandChip extends StatelessWidget {
  const BrandChip({
    super.key,
    required this.brand,
    required this.width,
    required this.onTap,
  });

  final HomeBrand brand;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    // The logo files are trimmed to the mark, so one box sizes them all:
    // square marks fill its height, wordmarks (Samsung, Sony) its width.
    final logoWidth = width * 0.76;
    final logoHeight = width * 0.42;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final radius = BorderRadius.circular(r.rw(16));

    // Shrinks to fit: the network logo's box is narrower than most names.
    final fallback = Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          brand.name,
          maxLines: 1,
          style: AppText.label(context, color: AppColors.navy),
        ),
      ),
    );

    return SizedBox(
      width: width,
      child: Column(
        children: [
          Material(
            // Site icons come on white, so their tile is white with a rim.
            color: brand.logoAsset == null ? AppColors.surface : AppColors.tile,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: brand.logoAsset == null
                  ? const BorderSide(color: AppColors.border)
                  : BorderSide.none,
            ),
            child: InkWell(
              key: ValueKey('home-brand-${brand.name}'),
              borderRadius: radius,
              onTap: onTap,
              child: SizedBox(
                width: width,
                height: width * 0.86,
                child: Center(
                  child: brand.logoAsset != null
                      ? Image.asset(
                          brand.logoAsset!,
                          width: logoWidth,
                          height: logoHeight,
                          fit: BoxFit.contain,
                          color: brand.color,
                          cacheWidth: cachePx(logoWidth, dpr),
                          errorBuilder: (_, _, _) => fallback,
                        )
                      : CachedNetworkImage(
                          imageUrl: ApiUrlResolver.sized(
                            brand.resolvedLogoUrl,
                            cachePx(logoHeight, dpr),
                          )!,
                          width: logoHeight,
                          height: logoHeight,
                          fit: BoxFit.contain,
                          memCacheWidth: cachePx(logoHeight, dpr),
                          fadeInDuration: const Duration(milliseconds: 150),
                          placeholder: (_, _) => fallback,
                          errorWidget: (_, _, _) => fallback,
                        ),
                ),
              ),
            ),
          ),
          SizedBox(height: r.rw(6)),
          Text(
            brand.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption(context, color: AppColors.navy),
          ),
        ],
      ),
    );
  }
}
