import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/categories_models.dart';

class CategoriesSearchBar extends StatelessWidget {
  const CategoriesSearchBar({super.key, this.onTap, this.onCameraTap});

  final VoidCallback? onTap;
  final VoidCallback? onCameraTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r.rw(16)),
          child: Ink(
            padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(10), r.rw(6), r.rh(10)),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(r.rw(16)),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: r.rw(8),
                  offset: Offset(0, r.rh(1)),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.search,
                  size: r.iconMd,
                  color: AppColors.textMuted,
                ),
                HGapPx(10),
                Expanded(
                  child: Text(
                    'Search shops, food, jobs...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onCameraTap,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: r.rw(36),
                    height: r.rw(36),
                    child: Icon(
                      LucideIcons.camera,
                      size: r.sp(18),
                      color: AppColors.textMuted,
                    ),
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

class CategoriesChipRow extends StatelessWidget {
  const CategoriesChipRow({
    super.key,
    required this.chips,
    required this.selectedSectionId,
    required this.onSelected,
  });

  final List<CategoryChipData> chips;
  final String selectedSectionId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      height: r.rh(36),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
        itemCount: chips.length,
        separatorBuilder: (_, _) => HGapPx(18),
        itemBuilder: (context, index) {
          final chip = chips[index];
          final selected = chip.sectionId == selectedSectionId;
          return GestureDetector(
            onTap: () => onSelected(chip.sectionId),
            behavior: HitTestBehavior.opaque,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  chip.label,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected
                        ? AppColors.homeNavy
                        : AppColors.textSecondary,
                  ),
                ),
                VGapPx(6),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: r.rh(2.5),
                  width: selected ? r.rw(22) : 0,
                  decoration: BoxDecoration(
                    color: AppColors.homeNavy,
                    borderRadius: BorderRadius.circular(r.rw(2)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class CategoriesSectionTitle extends StatelessWidget {
  const CategoriesSectionTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        r.homePadding.left,
        r.rh(22),
        r.homePadding.left,
        r.rh(12),
      ),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: r.sp(18),
          fontWeight: FontWeight.w800,
          color: AppColors.homeNavy,
        ),
      ),
    );
  }
}

class CategoriesTileRow extends StatelessWidget {
  const CategoriesTileRow({
    super.key,
    required this.items,
    required this.onTap,
    this.rows = 1,
  });

  final List<CategoryTileData> items;
  final ValueChanged<CategoryTileData> onTap;
  final int rows;

  /// Partial next tile so the row reads as a horizontal carousel.
  static const _singleRowVisibleCount = 3.35;
  static const _doubleRowVisibleCount = 3.25;
  static const _labelFontSize = 11.0;
  static const _labelHeightFactor = 1.2;
  static const _labelGap = 6.0;
  static const _rowGap = 12.0;

  static double itemWidthFor(BuildContext context, {int rows = 1}) {
    final r = context.r;
    final leftPad = r.homePadding.left;
    final gap = r.rw(10);
    final visibleCount = rows >= 2
        ? _doubleRowVisibleCount
        : _singleRowVisibleCount;
    return (MediaQuery.sizeOf(context).width - leftPad - 3 * gap) /
        visibleCount;
  }

  static double itemHeightFor(BuildContext context, {int rows = 1}) {
    final r = context.r;
    final labelHeight =
        MediaQuery.textScalerOf(context).scale(r.sp(_labelFontSize)) *
        _labelHeightFactor;
    return itemWidthFor(context, rows: rows) +
        r.rh(_labelGap) +
        labelHeight +
        2;
  }

  static double heightFor(BuildContext context, {int rows = 1}) {
    final r = context.r;
    final rowGap = rows >= 2 ? r.rh(_rowGap) : 0.0;
    return itemHeightFor(context, rows: rows) * rows + rowGap * (rows - 1);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final itemWidth = itemWidthFor(context, rows: rows);
    final itemHeight = itemHeightFor(context, rows: rows);
    final height = heightFor(context, rows: rows);
    final rowCount = rows <= 1 ? 1 : rows;
    final columns = rowCount <= 1
        ? items.length
        : (items.length / rowCount).ceil();

    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
        itemCount: columns,
        separatorBuilder: (_, _) => HGapPx(10),
        itemBuilder: (context, col) {
          return SizedBox(
            width: itemWidth,
            height: height,
            child: Column(
              children: [
                for (var row = 0; row < rowCount; row++) ...[
                  if (row > 0) VGapPx(_rowGap),
                  SizedBox(
                    width: itemWidth,
                    height: itemHeight,
                    child: _tileAt(row * columns + col),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _tileAt(int index) {
    if (index < 0 || index >= items.length) {
      return const SizedBox.shrink();
    }
    final item = items[index];
    return CategoryGridTile(item: item, onTap: () => onTap(item));
  }
}

class CategoryGridTile extends StatelessWidget {
  const CategoryGridTile({super.key, required this.item, this.onTap});

  final CategoryTileData item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: item.backgroundColor,
                borderRadius: BorderRadius.circular(r.rw(16)),
              ),
              child: Padding(
                padding: EdgeInsets.all(r.rw(6)),
                child: _CategoryFillImage(
                  imageUrl: item.imageUrl,
                  imageColor: item.backgroundColor,
                  placeholderIcon: item.placeholderIcon,
                  borderRadius: r.rw(12),
                ),
              ),
            ),
          ),
          VGapPx(CategoriesTileRow._labelGap),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                item.label,
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: r.sp(CategoriesTileRow._labelFontSize),
                  height: CategoriesTileRow._labelHeightFactor,
                  fontWeight: FontWeight.w600,
                  color: AppColors.homeNavy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CategorySpotlightCard extends StatelessWidget {
  const CategorySpotlightCard({super.key, required this.store, this.onTap});

  final CategorySpotlightStore store;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(16));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            color: store.backgroundColor,
            borderRadius: radius,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final imageHeight = constraints.maxHeight * 0.58;
              return Stack(
                children: [
                  Positioned(
                    left: r.rw(10),
                    top: r.rh(10),
                    right: r.rw(8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        store.title,
                        maxLines: 1,
                        softWrap: false,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          color: AppColors.homeNavy,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: r.rw(8),
                    right: r.rw(8),
                    bottom: r.rh(8),
                    height: imageHeight,
                    child: _CategoryFillImage(
                      imageUrl: store.imageUrl,
                      imageColor: store.backgroundColor,
                      placeholderIcon: store.placeholderIcon,
                      borderRadius: r.rw(12),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class CategoriesSpotlightRow extends StatelessWidget {
  const CategoriesSpotlightRow({
    super.key,
    required this.stores,
    required this.onTap,
  });

  final List<CategorySpotlightStore> stores;
  final ValueChanged<CategorySpotlightStore> onTap;

  /// Partial next card so the row reads as a horizontal carousel.
  static const _visibleCount = 2.45;

  static double cardWidthFor(BuildContext context) {
    final r = context.r;
    final leftPad = r.homePadding.left;
    final gap = r.rw(10);
    final screenWidth = MediaQuery.sizeOf(context).width;
    return (screenWidth - leftPad - 2 * gap) / _visibleCount;
  }

  static double cardHeightFor(BuildContext context) =>
      cardWidthFor(context) * 1.28;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final cardWidth = cardWidthFor(context);
    final cardHeight = cardHeightFor(context);

    return SizedBox(
      height: cardHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
        itemCount: stores.length,
        separatorBuilder: (_, _) => HGapPx(10),
        itemBuilder: (context, index) {
          final store = stores[index];
          return SizedBox(
            width: cardWidth,
            height: cardHeight,
            child: CategorySpotlightCard(
              store: store,
              onTap: () => onTap(store),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryFillImage extends StatelessWidget {
  const _CategoryFillImage({
    required this.imageColor,
    required this.placeholderIcon,
    required this.borderRadius,
    this.imageUrl,
  });

  final Color imageColor;
  final IconData placeholderIcon;
  final double borderRadius;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return HomeCardImage(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          imageColor: imageColor,
          placeholderIcon: placeholderIcon,
          imageUrl: imageUrl,
          borderRadius: BorderRadius.circular(borderRadius),
        );
      },
    );
  }
}
