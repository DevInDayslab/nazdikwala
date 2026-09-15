import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import 'home_card_image.dart';

abstract final class HomeCategoryAssets {
  static const shop = 'assets/images/home/category_shop.png';
  static const services = 'assets/images/home/category_services.png';
  static const jobs = 'assets/images/home/category_jobs.png';
  static const food = 'assets/images/home/category_food.png';
  static const fun = 'assets/images/home/category_fun.png';
  static const stay = 'assets/images/home/category_stay.png';
  static const more = 'assets/images/home/category_more.png';
}

class HomeCategoryItem {
  const HomeCategoryItem({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.iconBgColor,
    this.imageAsset,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color iconColor;
  final Color iconBgColor;
  final String? imageAsset;
  final VoidCallback? onTap;
}

class HomeCategoryRow extends StatelessWidget {
  const HomeCategoryRow({
    super.key,
    required this.items,
    this.selectedIndex,
  });

  final List<HomeCategoryItem> items;
  final int? selectedIndex;

  /// Full categories plus a partial next tile, so the row reads as scrollable.
  static const _visibleCount = 4.4;

  static double itemSizeFor(BuildContext context) {
    final r = context.r;
    final leftPad = r.homePadding.left;
    final gap = r.rw(12);
    final screenWidth = MediaQuery.sizeOf(context).width;
    return (screenWidth - leftPad - 4 * gap) / _visibleCount;
  }

  static const _labelFontSize = 11.0;
  static const _labelHeightFactor = 1.2;
  static const _labelGap = 8.0;

  static double heightFor(BuildContext context, {bool showSelection = false}) {
    final r = context.r;
    final labelHeight =
        MediaQuery.textScalerOf(context).scale(r.sp(_labelFontSize)) *
        _labelHeightFactor;
    // Extra 2px covers subpixel rounding from scaled font metrics.
    final selectionHeight = showSelection ? r.rh(4) + r.rh(3) + r.rh(6) : 0;
    return itemSizeFor(context) + r.rh(_labelGap) + labelHeight + 2 + selectionHeight;
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final itemSize = itemSizeFor(context);
    final gap = r.rw(12);
    final showSelection = selectedIndex != null;

    return SizedBox(
      height: heightFor(context, showSelection: showSelection),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        primary: false,
        padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(width: gap),
        itemBuilder: (context, index) {
          return _CategoryCircle(
            item: items[index],
            size: itemSize,
            isSelected: showSelection ? index == selectedIndex : null,
          );
        },
      ),
    );
  }
}

/// Compact sticky carousel shown under the search bar after the explore row collapses.
class HomeCategoryStrip extends StatelessWidget {
  const HomeCategoryStrip({
    super.key,
    required this.items,
    this.selectedIndex,
  });

  final List<HomeCategoryItem> items;
  final int? selectedIndex;

  /// Partial next tile so the strip reads as a horizontal carousel.
  static const _visibleCount = 5.2;
  static const _labelFontSize = 10.0;
  static const _labelHeightFactor = 1.2;

  static double glyphSizeFor(BuildContext context) => context.r.rw(40);

  static double heightFor(BuildContext context) {
    final r = context.r;
    final labelHeight =
        MediaQuery.textScalerOf(context).scale(r.sp(_labelFontSize)) *
        _labelHeightFactor;
    return glyphSizeFor(context) +
        r.rh(4) +
        labelHeight +
        r.rh(4) +
        r.rh(3) +
        r.rh(8) +
        2;
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final height = heightFor(context);
    final leftPad = r.homePadding.left;
    final itemWidth =
        (MediaQuery.sizeOf(context).width - leftPad) / _visibleCount;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.homeBg,
        border: Border(
          bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.9)),
        ),
      ),
      child: SizedBox(
        height: height,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          primary: false,
          padding: EdgeInsets.symmetric(horizontal: leftPad),
          itemCount: items.length,
          itemBuilder: (context, index) {
            return _CategoryStripItem(
              item: items[index],
              width: itemWidth,
              isSelected: index == selectedIndex,
            );
          },
        ),
      ),
    );
  }
}

class _CategoryStripItem extends StatelessWidget {
  const _CategoryStripItem({
    required this.item,
    required this.width,
    required this.isSelected,
  });

  final HomeCategoryItem item;
  final double width;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        child: SizedBox(
          width: width,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _CategoryGlyph(
                item: item,
                size: HomeCategoryStrip.glyphSizeFor(context),
              ),
              VGapPx(4),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: r.sp(HomeCategoryStrip._labelFontSize),
                  height: HomeCategoryStrip._labelHeightFactor,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: AppColors.homeNavy,
                ),
              ),
              VGapPx(4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                height: r.rh(3),
                width: isSelected ? r.rw(28) : 0,
                decoration: BoxDecoration(
                  color: AppColors.homeNavy,
                  borderRadius: BorderRadius.circular(r.rw(2)),
                ),
              ),
              VGapPx(6),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryCircle extends StatelessWidget {
  const _CategoryCircle({
    required this.item,
    required this.size,
    this.isSelected,
  });

  final HomeCategoryItem item;
  final double size;
  final bool? isSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final selected = isSelected == true;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(size / 2),
        child: SizedBox(
          width: size,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _CategoryGlyph(item: item, size: size),
              VGapPx(8),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: r.sp(HomeCategoryRow._labelFontSize),
                  height: HomeCategoryRow._labelHeightFactor,
                  fontWeight: selected || isSelected == null
                      ? FontWeight.w700
                      : FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              if (isSelected != null) ...[
                VGapPx(4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  height: r.rh(3),
                  width: selected ? r.rw(28) : 0,
                  decoration: BoxDecoration(
                    color: AppColors.homeNavy,
                    borderRadius: BorderRadius.circular(r.rw(2)),
                  ),
                ),
                VGapPx(6),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryGlyph extends StatelessWidget {
  const _CategoryGlyph({
    required this.item,
    required this.size,
  });

  final HomeCategoryItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final asset = item.imageAsset;
    final plateLight = Color.lerp(Colors.white, item.iconColor, 0.22)!;
    final plateDeep = Color.lerp(Colors.white, item.iconColor, 0.38)!;
    final rim = item.iconColor.withValues(alpha: 0.42);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [plateLight, plateDeep],
        ),
        border: Border.all(color: rim, width: (size * 0.03).clamp(1.4, 2.4)),
        boxShadow: [
          BoxShadow(
            color: item.iconColor.withValues(alpha: 0.32),
            blurRadius: r.rw(12),
            offset: Offset(0, r.rh(4)),
          ),
          BoxShadow(
            color: item.iconColor.withValues(alpha: 0.12),
            blurRadius: r.rw(4),
            offset: Offset(0, r.rh(1)),
          ),
        ],
      ),
      child: ClipOval(
        child: asset != null
            ? Transform.scale(
                scale: 1.12,
                child: Image.asset(
                  asset,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                  cacheWidth: cachePx(size, View.of(context).devicePixelRatio),
                  cacheHeight: cachePx(size, View.of(context).devicePixelRatio),
                ),
              )
            : ColoredBox(
                color: plateLight,
                child: Icon(
                  item.icon,
                  size: size * 0.42,
                  color: item.iconColor,
                ),
              ),
      ),
    );
  }
}
