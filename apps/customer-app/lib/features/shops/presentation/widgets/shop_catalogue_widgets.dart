import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/shop_catalogue_models.dart';

const _addGreen = Color(0xFF0F8A3C);
const _imageBg = Color(0xFFF3F4F6);
const _promoBlue = Color(0xFF2563EB);

class ShopCatalogueHeader extends StatelessWidget {
  const ShopCatalogueHeader({
    super.key,
    required this.title,
    required this.addressLine,
    required this.searching,
    required this.searchController,
    required this.onBack,
    required this.onToggleSearch,
    required this.onShare,
    required this.onAddressTap,
    required this.onSearchChanged,
  });

  final String title;
  final String addressLine;
  final bool searching;
  final TextEditingController searchController;
  final VoidCallback onBack;
  final VoidCallback onToggleSearch;
  final VoidCallback onShare;
  final VoidCallback onAddressTap;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.headerPadding(top: 4, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppBackButton(onPressed: onBack),
              SizedBox(width: r.headerBackGap),
              Expanded(
                child: searching
                    ? TextField(
                        controller: searchController,
                        autofocus: true,
                        onChanged: onSearchChanged,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'Search in $title',
                          hintStyle: GoogleFonts.figtree(
                            fontSize: r.sp(14),
                            color: AppColors.textMuted,
                          ),
                          border: InputBorder.none,
                        ),
                      )
                    : Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(22),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.1,
                        ),
                      ),
              ),
              IconButton(
                onPressed: onToggleSearch,
                icon: Icon(
                  searching ? LucideIcons.x : LucideIcons.search,
                  size: r.iconSm,
                  color: AppColors.textPrimary,
                ),
              ),
              IconButton(
                onPressed: onShare,
                icon: Icon(
                  LucideIcons.share2,
                  size: r.iconSm,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(left: r.rw(12), right: r.rw(8)),
            child: InkWell(
              onTap: onAddressTap,
              borderRadius: BorderRadius.circular(r.radiusSm),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      addressLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  HGapPx(4),
                  Icon(
                    LucideIcons.chevronDown,
                    size: r.sp(14),
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ShopCatalogueFilterBar extends StatelessWidget {
  const ShopCatalogueFilterBar({
    super.key,
    required this.showVegFilter,
    required this.vegOnly,
    required this.offersOnly,
    required this.sort,
    required this.onFilters,
    required this.onSort,
    required this.onToggleVeg,
  });

  final bool showVegFilter;
  final bool vegOnly;
  final bool offersOnly;
  final CatalogueSortType sort;
  final VoidCallback onFilters;
  final VoidCallback onSort;
  final VoidCallback onToggleVeg;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final chips = <Widget>[
      _Chip(
        label: 'Filters',
        icon: LucideIcons.slidersHorizontal,
        selected: offersOnly || vegOnly,
        onTap: onFilters,
      ),
      _Chip(
        label: sort == CatalogueSortType.relevance ? 'Sort' : _sortLabel(sort),
        icon: LucideIcons.arrowUpDown,
        selected: sort != CatalogueSortType.relevance,
        onTap: onSort,
      ),
      if (showVegFilter)
        _Chip(
          label: 'Veg',
          selected: vegOnly,
          onTap: onToggleVeg,
          leading: const DietMark(isVeg: true, size: 12),
        ),
    ];

    return SizedBox(
      height: r.rh(38),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
        itemCount: chips.length,
        separatorBuilder: (_, _) => HGapPx(8),
        itemBuilder: (_, index) => chips[index],
      ),
    );
  }

  static String _sortLabel(CatalogueSortType sort) {
    return switch (sort) {
      CatalogueSortType.relevance => 'Sort',
      CatalogueSortType.priceLowToHigh => 'Price: Low',
      CatalogueSortType.priceHighToLow => 'Price: High',
      CatalogueSortType.rating => 'Rating',
    };
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.onTap,
    this.icon,
    this.leading,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? leading;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = selected ? _addGreen : AppColors.textPrimary;

    return Material(
      color: selected ? const Color(0xFFECFDF3) : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? _addGreen.withValues(alpha: 0.45)
              : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(12),
            vertical: r.rh(7),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, HGapPx(6)],
              if (icon != null) ...[
                Icon(icon, size: r.sp(13), color: color),
                HGapPx(6),
              ],
              Text(
                label,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShopCatalogueSidebar extends StatelessWidget {
  const ShopCatalogueSidebar({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
  });

  final List<ShopCatalogueCategory> categories;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final width = r.rw(70);

    return SizedBox(
      width: width,
      child: ListView.builder(
        padding: EdgeInsets.only(top: r.rh(8), bottom: r.rh(120)),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final selected = category.id == selectedId;
          return InkWell(
            onTap: () => onSelected(category.id),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: r.rh(10)),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFFECFDF3) : Colors.transparent,
                border: Border(
                  left: BorderSide(
                    color: selected ? _addGreen : Colors.transparent,
                    width: 3,
                  ),
                ),
              ),
              child: Column(
                children: [
                  HomeCardImage(
                    width: r.rw(48),
                    height: r.rw(48),
                    imageColor: category.imageColor,
                    placeholderIcon: category.placeholderIcon,
                    imageUrl: category.imageUrl,
                    borderRadius: BorderRadius.circular(r.rw(24)),
                  ),
                  VGapPx(6),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
                    child: Text(
                      category.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(10),
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected ? _addGreen : AppColors.textSecondary,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class ShopCatalogueProductCard extends StatelessWidget {
  const ShopCatalogueProductCard({
    super.key,
    required this.product,
    required this.quantity,
    required this.wishlisted,
    required this.onOpen,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
    required this.onToggleWishlist,
  });

  final ShopCatalogueProduct product;
  final int quantity;
  final bool wishlisted;
  final VoidCallback onOpen;
  final VoidCallback onAdd;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onToggleWishlist;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Padding(
          padding: EdgeInsets.only(bottom: r.rh(2)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(
                        color: _imageBg,
                        child: Padding(
                          padding: EdgeInsets.all(r.rw(4)),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return HomeCardImage(
                                width: constraints.maxWidth,
                                height: constraints.maxHeight,
                                imageColor: product.imageColor,
                                placeholderIcon: product.placeholderIcon,
                                imageUrl: product.imageUrl,
                                borderRadius: BorderRadius.circular(r.radiusSm),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: r.rh(6),
                      right: r.rw(6),
                      child: _RoundIconButton(
                        icon: wishlisted
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: wishlisted
                            ? AppColors.error
                            : AppColors.textPrimary,
                        onTap: onToggleWishlist,
                      ),
                    ),
                    if (product.galleryCount > 1)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: r.rh(22),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            product.galleryCount.clamp(1, 4),
                            (index) {
                              return Container(
                                width: r.rw(5),
                                height: r.rw(5),
                                margin: EdgeInsets.symmetric(
                                  horizontal: r.rw(2),
                                ),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: index == 0
                                      ? AppColors.textPrimary
                                      : AppColors.textMuted.withValues(
                                          alpha: 0.5,
                                        ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    if (product.isAd)
                      Positioned(
                        left: r.rw(8),
                        bottom: r.rh(8),
                        child: Text(
                          'Ad',
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(10),
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    if (product.isVeg != null)
                      Positioned(
                        right: r.rw(8),
                        bottom: r.rh(8),
                        child: DietMark(isVeg: product.isVeg!),
                      ),
                  ],
                ),
              ),
              VGapPx(6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.quantityLabel ?? '1 unit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  quantity > 0
                      ? _QtyStepper(
                          quantity: quantity,
                          onDecrement: onDecrement,
                          onIncrement: onIncrement,
                        )
                      : _AddButton(onTap: onAdd),
                ],
              ),
              if (product.optionCount != null) ...[
                VGapPx(2),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${product.optionCount} options',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(10),
                      fontWeight: FontWeight.w600,
                      color: _addGreen,
                    ),
                  ),
                ),
              ],
              VGapPx(6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    Text(
                      product.salePrice,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(16),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (product.hasDiscount) ...[
                      HGapPx(6),
                      Text(
                        product.mrp,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (product.promoLabel != null) ...[
                VGapPx(2),
                Text(
                  product.promoLabel!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w600,
                    color: product.discountPercent >= 25
                        ? _promoBlue
                        : _addGreen,
                  ),
                ),
              ],
              VGapPx(4),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),
              if (product.rating != null) ...[
                VGapPx(4),
                Row(
                  children: [
                    ...List.generate(5, (index) {
                      return Icon(
                        index < product.rating!.round()
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: r.sp(12),
                        color: const Color(0xFFFBBF24),
                      );
                    }),
                    if (product.reviewCountLabel != null) ...[
                      HGapPx(4),
                      Flexible(
                        child: Text(
                          product.reviewCountLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(11),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              if (product.etaLabel != null || product.stockLeft != null) ...[
                VGapPx(6),
                Row(
                  children: [
                    if (product.etaLabel != null) ...[
                      Icon(
                        LucideIcons.clock,
                        size: r.sp(11),
                        color: AppColors.textMuted,
                      ),
                      HGapPx(4),
                      Flexible(
                        child: Text(
                          product.etaLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(11),
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                    if (product.stockLeft != null) ...[
                      HGapPx(10),
                      Icon(
                        LucideIcons.package,
                        size: r.sp(11),
                        color: AppColors.warning,
                      ),
                      HGapPx(4),
                      Text(
                        '${product.stockLeft} left',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w600,
                          color: AppColors.warning,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ShopCatalogueViewCartBar extends StatelessWidget {
  const ShopCatalogueViewCartBar({
    super.key,
    required this.itemCount,
    required this.priceLabel,
    required this.onTap,
  });

  final int itemCount;
  final String priceLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final itemLabel = '$itemCount ${itemCount == 1 ? 'item' : 'items'}';

    final textStyle = GoogleFonts.figtree(
      fontSize: r.sp(16),
      fontWeight: FontWeight.w700,
      color: Colors.white,
    );

    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: r.rh(8)),
      child: Padding(
        key: const Key('shop-catalogue-view-cart'),
        padding: EdgeInsets.fromLTRB(
          r.screenPadding.left,
          r.rh(6),
          r.screenPadding.right,
          0,
        ),
        child: Semantics(
          button: true,
          label: '$itemLabel, $priceLabel. View cart',
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r.rw(22)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.24),
                  blurRadius: r.rw(16),
                  offset: Offset(0, r.rh(6)),
                ),
              ],
            ),
            child: Material(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(r.rw(22)),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(r.rw(22)),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(20),
                    vertical: r.rh(15),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.shoppingCart,
                        size: r.sp(21),
                        color: Colors.white,
                      ),
                      HGapPx(12),
                      Expanded(
                        child: Text(
                          '$itemLabel • $priceLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyle,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: r.rh(24),
                        margin: EdgeInsets.symmetric(horizontal: r.rw(14)),
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                      Text('View Cart', style: textStyle),
                      HGapPx(6),
                      Icon(
                        LucideIcons.arrowRight,
                        size: r.sp(18),
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ShopCatalogueDeliveryBanner extends StatelessWidget {
  const ShopCatalogueDeliveryBanner({
    super.key,
    required this.remaining,
    required this.onClose,
  });

  final int remaining;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final unlocked = remaining <= 0;

    return Material(
      color: AppColors.surface,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(r.radiusLg),
      child: Padding(
        padding: EdgeInsets.fromLTRB(r.rw(12), r.rh(10), r.rw(4), r.rh(10)),
        child: Row(
          children: [
            Icon(LucideIcons.bike, size: r.sp(22), color: _promoBlue),
            HGapPx(10),
            Expanded(
              child: Text(
                unlocked
                    ? 'Free delivery unlocked ✨'
                    : 'Free delivery just for you ✨ Add products worth ₹$remaining >',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
            ),
            IconButton(
              onPressed: onClose,
              icon: Icon(
                LucideIcons.x,
                size: r.sp(16),
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DietMark extends StatelessWidget {
  const DietMark({super.key, required this.isVeg, this.size = 14});

  final bool isVeg;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = isVeg ? _addGreen : const Color(0xFFB91C1C);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Center(
        child: Container(
          width: size * 0.42,
          height: size * 0.42,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.radiusSm),
        side: const BorderSide(color: _addGreen, width: 1.4),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusSm),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(5),
          ),
          child: Text(
            'ADD',
            style: GoogleFonts.figtree(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w800,
              color: _addGreen,
            ),
          ),
        ),
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      decoration: BoxDecoration(
        color: _addGreen,
        borderRadius: BorderRadius.circular(r.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperIcon(icon: LucideIcons.minus, onTap: onDecrement),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: r.rw(6)),
            child: Text(
              '$quantity',
              style: GoogleFonts.figtree(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          _StepperIcon(icon: LucideIcons.plus, onTap: onIncrement),
        ],
      ),
    );
  }
}

class _StepperIcon extends StatelessWidget {
  const _StepperIcon({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(r.rw(6)),
        child: Icon(icon, size: r.sp(12), color: Colors.white),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: EdgeInsets.all(r.rw(5)),
          child: Icon(icon, size: r.sp(14), color: color),
        ),
      ),
    );
  }
}

Future<void> showCatalogueSortSheet({
  required BuildContext context,
  required CatalogueSortType selected,
  required ValueChanged<CatalogueSortType> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.r.radiusXl),
      ),
    ),
    builder: (context) {
      final r = context.r;
      const options = {
        CatalogueSortType.relevance: 'Relevance',
        CatalogueSortType.priceLowToHigh: 'Price: low to high',
        CatalogueSortType.priceHighToLow: 'Price: high to low',
        CatalogueSortType.rating: 'Rating',
      };
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(8), r.rw(8), r.rh(12)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in options.entries)
                ListTile(
                  title: Text(entry.value),
                  trailing: selected == entry.key
                      ? const Icon(LucideIcons.check, color: _addGreen)
                      : null,
                  onTap: () {
                    Navigator.pop(context);
                    onSelected(entry.key);
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> showCatalogueFiltersSheet({
  required BuildContext context,
  required bool showVegFilter,
  required bool vegOnly,
  required bool offersOnly,
  required ValueChanged<bool> onVegChanged,
  required ValueChanged<bool> onOffersChanged,
}) {
  var veg = vegOnly;
  var offers = offersOnly;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.r.radiusXl),
      ),
    ),
    builder: (context) {
      final r = context.r;
      return StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                r.screenPadding.left,
                r.rh(8),
                r.screenPadding.right,
                r.rh(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Filters',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(18),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (showVegFilter)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Veg only'),
                      value: veg,
                      activeThumbColor: _addGreen,
                      onChanged: (value) {
                        setModalState(() => veg = value);
                        onVegChanged(value);
                      },
                    ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Offers only'),
                    value: offers,
                    activeThumbColor: _addGreen,
                    onChanged: (value) {
                      setModalState(() => offers = value);
                      onOffersChanged(value);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> copyCatalogueShareText(BuildContext context, String shopName) {
  return Clipboard.setData(
    ClipboardData(text: 'Browse $shopName catalogue on Gloxal'),
  );
}
