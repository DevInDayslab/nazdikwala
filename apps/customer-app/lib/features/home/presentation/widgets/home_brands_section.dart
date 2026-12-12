import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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

  void _showAll(BuildContext context) {
    final r = context.r;
    final tile = (MediaQuery.sizeOf(context).width - r.rw(68)) / 4;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.rw(24))),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), r.rw(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('All brands', style: AppText.headline(context)),
              VGapPx(14),
              Wrap(
                spacing: r.rw(12),
                runSpacing: r.rw(12),
                children: [
                  for (final brand in brands)
                    _BrandChip(
                      brand: brand,
                      width: tile,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        onBrandTap(brand.name);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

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
          // All eight fit in the grid; more open in a sheet.
          actionLabel: 'View all',
          onSeeAll: brands.length > 8 ? () => _showAll(context) : null,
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
                  for (final brand in brands.take(8))
                    _BrandChip(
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

class _BrandChip extends StatelessWidget {
  const _BrandChip({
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

    final fallback = Center(
      child: Text(
        brand.name,
        maxLines: 1,
        style: AppText.label(context, color: AppColors.navy),
      ),
    );

    return SizedBox(
      width: width,
      child: Column(
        children: [
          Material(
            color: AppColors.tile,
            borderRadius: radius,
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
