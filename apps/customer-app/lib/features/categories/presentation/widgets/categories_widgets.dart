import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../home/presentation/widgets/home_category_row.dart';
import '../../data/categories_models.dart';

HomeCategoryItem _categoryItemFor(
  CategoryChipData chip, {
  VoidCallback? onTap,
}) {
  final visual = _visualFor(chip.sectionId);
  return HomeCategoryItem(
    icon: visual.icon,
    label: chip.label,
    iconColor: visual.color,
    iconBgColor: visual.background,
    imageAsset: visual.asset,
    onTap: onTap,
  );
}

({
  IconData icon,
  Color color,
  Color background,
  String asset,
}) _visualFor(String sectionId) {
  switch (sectionId) {
    case 'shop':
      return (
        icon: LucideIcons.store,
        color: AppColors.categoryShop,
        background: AppColors.categoryShopBg,
        asset: HomeCategoryAssets.shop,
      );
    case 'services':
      return (
        icon: LucideIcons.wrench,
        color: AppColors.categoryServices,
        background: AppColors.categoryServicesBg,
        asset: HomeCategoryAssets.services,
      );
    case 'food':
      return (
        icon: LucideIcons.utensils,
        color: AppColors.categoryFood,
        background: AppColors.categoryFoodBg,
        asset: HomeCategoryAssets.food,
      );
    case 'jobs':
      return (
        icon: LucideIcons.briefcase,
        color: AppColors.categoryJobs,
        background: AppColors.categoryJobsBg,
        asset: HomeCategoryAssets.jobs,
      );
    case 'spotlight':
      return (
        icon: LucideIcons.layoutGrid,
        color: AppColors.textSecondary,
        background: AppColors.background,
        asset: HomeCategoryAssets.more,
      );
    case 'lifestyle':
      return (
        icon: LucideIcons.ticket,
        color: AppColors.categoryFun,
        background: AppColors.categoryFunBg,
        asset: HomeCategoryAssets.fun,
      );
    case 'experiences':
      return (
        icon: LucideIcons.building2,
        color: AppColors.categoryStay,
        background: AppColors.categoryStayBg,
        asset: HomeCategoryAssets.stay,
      );
    default:
      return (
        icon: LucideIcons.layoutGrid,
        color: AppColors.textSecondary,
        background: AppColors.background,
        asset: HomeCategoryAssets.more,
      );
  }
}

class CategoriesSearchBar extends StatefulWidget {
  const CategoriesSearchBar({super.key, this.onTap, this.onCameraTap});

  final VoidCallback? onTap;
  final VoidCallback? onCameraTap;

  @override
  State<CategoriesSearchBar> createState() => _CategoriesSearchBarState();
}

class _CategoriesSearchBarState extends State<CategoriesSearchBar> {
  static const _placeholders = [
    'Search shops, food, jobs...',
    'Search Products',
    'Search Services',
    'Search nearby stores...',
  ];

  static const _cycleDuration = Duration(seconds: 2);
  static const _animationDuration = Duration(milliseconds: 350);

  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_cycleDuration, (_) {
      if (!mounted) return;
      setState(() {
        _index = (_index + 1) % _placeholders.length;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final placeholderStyle = GoogleFonts.inter(
      fontSize: r.sp(13),
      fontWeight: FontWeight.w400,
      color: AppColors.textMuted,
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(r.rw(28)),
          child: Ink(
            padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(10), r.rw(6), r.rh(10)),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(r.rw(28)),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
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
                  child: ClipRect(
                    child: AnimatedSwitcher(
                      duration: _animationDuration,
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      layoutBuilder: (currentChild, previousChildren) {
                        return Stack(
                          alignment: Alignment.centerLeft,
                          children: <Widget>[
                            ...previousChildren,
                            ?currentChild,
                          ],
                        );
                      },
                      transitionBuilder: (child, animation) {
                        final offset = Tween<Offset>(
                          begin: const Offset(0, 0.7),
                          end: Offset.zero,
                        ).animate(animation);
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: offset,
                            child: child,
                          ),
                        );
                      },
                      child: Text(
                        _placeholders[_index],
                        key: ValueKey(_index),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: placeholderStyle,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: widget.onCameraTap,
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

class CategoriesChipHeaderDelegate extends SliverPersistentHeaderDelegate {
  CategoriesChipHeaderDelegate({
    required this.chips,
    required this.selectedSectionId,
    required this.onSelected,
    required this.maxExtent,
    required this.minExtent,
  });

  final List<CategoryChipData> chips;
  final String selectedSectionId;
  final ValueChanged<String> onSelected;

  @override
  final double maxExtent;

  @override
  final double minExtent;

  static double maxExtentFor(BuildContext context) {
    final r = context.r;
    return HomeCategoryRow.heightFor(context, showSelection: true) +
        r.rh(8) +
        r.rh(8);
  }

  static double minExtentFor(BuildContext context) {
    return HomeCategoryStrip.heightFor(context);
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = (maxExtent - minExtent).clamp(1.0, double.infinity);
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final largeOpacity = (1.0 - t / 0.55).clamp(0.0, 1.0);
    final compactOpacity = ((t - 0.38) / 0.42).clamp(0.0, 1.0);

    final selectedIndex = chips.indexWhere(
      (c) => c.sectionId == selectedSectionId,
    );
    final resolvedIndex = selectedIndex < 0 ? null : selectedIndex;
    final items = [
      for (final chip in chips)
        _categoryItemFor(chip, onTap: () => onSelected(chip.sectionId)),
    ];

    return ClipRect(
      child: ColoredBox(
        color: AppColors.homeBg,
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              ignoring: largeOpacity < 0.2,
              child: Opacity(
                opacity: largeOpacity,
                child: Transform.scale(
                  alignment: Alignment.topCenter,
                  scale: 1.0 - (0.1 * t),
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    maxHeight: double.infinity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const VGapPx(8),
                        HomeCategoryRow(items: items, selectedIndex: resolvedIndex),
                        const VGapPx(8),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              ignoring: compactOpacity < 0.5,
              child: Opacity(
                opacity: compactOpacity,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: HomeCategoryStrip(
                    items: items,
                    selectedIndex: resolvedIndex,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant CategoriesChipHeaderDelegate oldDelegate) {
    return maxExtent != oldDelegate.maxExtent ||
        minExtent != oldDelegate.minExtent ||
        selectedSectionId != oldDelegate.selectedSectionId ||
        chips.length != oldDelegate.chips.length;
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
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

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
    if (stores.isEmpty) {
      return const SizedBox.shrink();
    }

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

/// Pulsing browse layout while shop/service discovery loads (API mode).
class CategoriesBrowseSkeleton extends StatelessWidget {
  const CategoriesBrowseSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final tileWidth = CategoriesTileRow.itemWidthFor(context);
    final tileRowHeight = CategoriesTileRow.heightFor(context);
    final spotlightHeight = CategoriesSpotlightRow.cardHeightFor(context);
    final spotlightWidth = CategoriesSpotlightRow.cardWidthFor(context);

    return SkeletonPulse(
      child: Column(
        key: const Key('categories-browse-skeleton'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var section = 0; section < 3; section++) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(
                r.homePadding.left,
                r.rh(22),
                r.homePadding.left,
                r.rh(12),
              ),
              child: SkeletonBar(
                height: r.rh(18),
                width: r.rw(128 + section * 24.0),
                radius: 4,
              ),
            ),
            SizedBox(
              height: tileRowHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
                itemCount: 4,
                separatorBuilder: (_, _) => HGapPx(10),
                itemBuilder: (_, _) {
                  return SizedBox(
                    width: tileWidth,
                    child: Column(
                      children: [
                        Expanded(
                          child: SkeletonBar(
                            height: double.infinity,
                            radius: r.rw(16),
                          ),
                        ),
                        VGapPx(6),
                        SkeletonBar(
                          height: r.rh(11),
                          width: r.rw(52),
                          radius: 4,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(
              r.homePadding.left,
              r.rh(22),
              r.homePadding.left,
              r.rh(12),
            ),
            child: SkeletonBar(height: r.rh(18), width: r.rw(168), radius: 4),
          ),
          SizedBox(
            height: spotlightHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
              itemCount: 3,
              separatorBuilder: (_, _) => HGapPx(10),
              itemBuilder: (_, _) {
                return SkeletonBar(
                  height: spotlightHeight,
                  width: spotlightWidth,
                  radius: r.rw(16),
                );
              },
            ),
          ),
          VGapPx(28),
        ],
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
