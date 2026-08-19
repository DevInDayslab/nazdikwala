import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomeCategoryItem {
  const HomeCategoryItem({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.iconBgColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color iconColor;
  final Color iconBgColor;
  final VoidCallback? onTap;
}

class HomeCategoryRow extends StatelessWidget {
  const HomeCategoryRow({super.key, required this.items});

  final List<HomeCategoryItem> items;

  /// Full categories plus a partial next tile, so the row reads as scrollable.
  static const _visibleCount = 4.4;

  static double itemSizeFor(BuildContext context) {
    final r = context.r;
    final leftPad = r.screenPadding.left;
    final gap = r.rw(12);
    final screenWidth = MediaQuery.sizeOf(context).width;
    return (screenWidth - leftPad - 4 * gap) / _visibleCount;
  }

  static const _labelFontSize = 11.0;
  static const _labelHeightFactor = 1.2;
  static const _labelGap = 8.0;

  static double heightFor(BuildContext context) {
    final r = context.r;
    final labelHeight =
        MediaQuery.textScalerOf(context).scale(r.sp(_labelFontSize)) *
        _labelHeightFactor;
    // Extra 2px covers subpixel rounding from scaled font metrics.
    return itemSizeFor(context) + r.rh(_labelGap) + labelHeight + 2;
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final itemSize = itemSizeFor(context);
    final gap = r.rw(12);

    return SizedBox(
      height: heightFor(context),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        primary: false,
        padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(width: gap),
        itemBuilder: (context, index) {
          return _CategoryCircle(item: items[index], size: itemSize);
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
    this.selectedIndex = 0,
  });

  final List<HomeCategoryItem> items;
  final int selectedIndex;

  /// Partial next tile so the strip reads as a horizontal carousel.
  static const _visibleCount = 5.2;

  static double heightFor(BuildContext context) => context.r.rh(76);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final height = heightFor(context);
    final leftPad = r.screenPadding.left;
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
          padding: EdgeInsets.symmetric(horizontal: leftPad / 2),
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
    final color = isSelected ? AppColors.homeNavy : item.iconColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        child: SizedBox(
          width: width,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(item.icon, size: r.sp(22), color: color),
              VGapPx(4),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: r.sp(10),
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: AppColors.homeNavy,
                ),
              ),
              VGapPx(6),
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
  const _CategoryCircle({required this.item, required this.size});

  final HomeCategoryItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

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
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      item.iconBgColor,
                      item.iconBgColor.withValues(alpha: 0.65),
                    ],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: item.iconColor.withValues(alpha: 0.18),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: item.iconColor.withValues(alpha: 0.12),
                      blurRadius: r.rw(10),
                      offset: Offset(0, r.rh(4)),
                    ),
                  ],
                ),
                child: Icon(item.icon, size: r.sp(24), color: item.iconColor),
              ),
              VGapPx(8),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: r.sp(HomeCategoryRow._labelFontSize),
                  height: HomeCategoryRow._labelHeightFactor,
                  fontWeight: FontWeight.w700,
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
