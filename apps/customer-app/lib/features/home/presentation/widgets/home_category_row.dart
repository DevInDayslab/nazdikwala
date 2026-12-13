import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fit_or_scroll.dart';
import 'home_card_image.dart';

abstract final class HomeCategoryAssets {
  static const _dir = 'assets/images/home/icons3d';
  static const shop = '$_dir/shopping-bag.png';
  static const services = '$_dir/wrench.png';
  static const jobs = '$_dir/briefcase.png';
  static const food = '$_dir/burger.png';
  static const fun = '$_dir/popcorn.png';
  static const stay = '$_dir/bed.png';
  static const nearbyDeals = '$_dir/price-tag.png';
  static const globalSearch = '$_dir/globe-on-stand.png';
  static const buySell = '$_dir/parcel-box.png';
  static const topRated = '$_dir/star.png';
  static const favourites = '$_dir/red-heart.png';
  static const emergency = '$_dir/emergency-beacon.png';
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
  const HomeCategoryRow({super.key, required this.items, this.selectedIndex});

  final List<HomeCategoryItem> items;
  final int? selectedIndex;

  static const _gap = 0.0;
  static const _minItemWidth = 64.0;
  static const _pictureSize = 48.0;

  static double _itemWidthFor(BuildContext context, int count) {
    final r = context.r;
    return fitOrScrollItemWidth(
      available: MediaQuery.sizeOf(context).width - 2 * r.homePadding.left,
      count: count,
      minItemWidth: r.rw(_minItemWidth),
      gap: r.rw(_gap),
    );
  }

  /// Picture size: the item width, capped so a short row stays in proportion.
  static double itemSizeFor(BuildContext context, {int count = 7}) =>
      math.min(_itemWidthFor(context, count), context.r.rw(_pictureSize));

  static const _labelFontSize = 12.0;
  static const _labelHeightFactor = 1.25;
  static const _labelGap = 4.0;

  static double heightFor(
    BuildContext context, {
    bool showSelection = false,
    int count = 7,
  }) {
    final r = context.r;
    final labelHeight =
        MediaQuery.textScalerOf(context).scale(r.sp(_labelFontSize)) *
        _labelHeightFactor;
    // Extra 2px covers subpixel rounding from scaled font metrics.
    final selectionHeight = showSelection ? r.rh(6) + r.rh(3) + 1 : 0;
    return itemSizeFor(context, count: count) +
        r.rh(_labelGap) +
        labelHeight +
        2 +
        selectionHeight;
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final itemSize = itemSizeFor(context, count: items.length);
    final itemWidth = _itemWidthFor(context, items.length);
    final gap = r.rw(_gap);
    final showSelection = selectedIndex != null;

    return Container(
      // Hairline the selection marker sits on.
      decoration: showSelection
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            )
          : null,
      height: heightFor(
        context,
        showSelection: showSelection,
        count: items.length,
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        primary: false,
        padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(width: gap),
        itemBuilder: (context, index) {
          return _CategoryCircle(
            key: Key('category-item-$index'),
            item: items[index],
            width: itemWidth,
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
  const HomeCategoryStrip({super.key, required this.items, this.selectedIndex});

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
                style: GoogleFonts.figtree(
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
    super.key,
    required this.item,
    required this.width,
    required this.size,
    this.isSelected,
  });

  final HomeCategoryItem item;
  final double width;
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
          width: width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _CategoryGlyph(item: item, size: size),
              VGapPx(4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: AppText.caption(
                    context,
                    color: AppColors.navy,
                  ).copyWith(fontWeight: selected ? FontWeight.w700 : null),
                ),
              ),
              if (isSelected != null) ...[
                VGapPx(6),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  height: r.rh(3),
                  width: selected ? width : 0,
                  decoration: BoxDecoration(
                    color: AppColors.brandOrange,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(r.rw(3)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryGlyph extends StatelessWidget {
  const _CategoryGlyph({required this.item, required this.size});

  final HomeCategoryItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = item.imageAsset;
    return SizedBox(
      width: size,
      height: size,
      child: asset != null
          ? Padding(
              padding: EdgeInsets.all(size * 0.06),
              child: Image.asset(
                asset,
                fit: BoxFit.contain,
                cacheWidth: cachePx(
                  size,
                  MediaQuery.devicePixelRatioOf(context),
                ),
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) =>
                    Icon(item.icon, color: AppColors.navy, size: size * 0.5),
              ),
            )
          : Center(
              child: Icon(item.icon, color: AppColors.navy, size: size * 0.6),
            ),
    );
  }
}
