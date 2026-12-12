import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import 'home_card_image.dart';
import 'home_section_header.dart';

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
              Text(
                'All brands',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(18),
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              VGapPx(14),
              Wrap(
                spacing: r.rw(12),
                runSpacing: r.rw(12),
                children: [
                  for (final brand in brands)
                    _BrandChip(
                      brand: brand,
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
          actionLabel: 'View all',
          onSeeAll: () => _showAll(context),
        ),
        VGapPx(12),
        SizedBox(
          // Extra room below so the chip shadow isn't clipped.
          height: _BrandChip.size(r) + r.rw(36),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: r.homePadding.copyWith(top: 0, bottom: r.rw(12)),
            itemCount: brands.length,
            separatorBuilder: (_, _) => SizedBox(width: r.rw(12)),
            itemBuilder: (context, i) => _BrandChip(
              brand: brands[i],
              onTap: () => onBrandTap(brands[i].name),
            ),
          ),
        ),
      ],
    );
  }
}

class _BrandChip extends StatelessWidget {
  const _BrandChip({required this.brand, required this.onTap});

  final HomeBrand brand;
  final VoidCallback onTap;

  static double size(AppResponsive r) => r.rw(64);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final d = size(r);
    final logo = r.rw(36);
    final dpr = MediaQuery.devicePixelRatioOf(context);

    final fallback = Center(
      child: Text(
        brand.name,
        maxLines: 1,
        style: GoogleFonts.figtree(
          fontSize: r.sp(11),
          fontWeight: FontWeight.w800,
          color: AppColors.navy,
        ),
      ),
    );

    final chip = Tooltip(
      message: brand.name,
      child: Container(
        width: d,
        height: d,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: ValueKey('home-brand-${brand.name}'),
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Center(
              child: brand.logoAsset != null
                  ? Image.asset(
                      brand.logoAsset!,
                      // Wider than tall: square marks are capped by height,
                      // wordmarks (Samsung, Sony) by width, so both read.
                      width: r.rw(46),
                      height: r.rw(30),
                      fit: BoxFit.contain,
                      cacheWidth: cachePx(r.rw(46), dpr),
                      errorBuilder: (_, _, _) => fallback,
                    )
                  : CachedNetworkImage(
                      imageUrl: brand.resolvedLogoUrl,
                      width: logo,
                      height: logo,
                      fit: BoxFit.contain,
                      memCacheWidth: cachePx(logo, dpr),
                      fadeInDuration: const Duration(milliseconds: 150),
                      placeholder: (_, _) => fallback,
                      errorWidget: (_, _, _) => fallback,
                    ),
            ),
          ),
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        chip,
        SizedBox(height: r.rw(6)),
        SizedBox(
          width: d + r.rw(8),
          child: Text(
            brand.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: r.sp(11),
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
