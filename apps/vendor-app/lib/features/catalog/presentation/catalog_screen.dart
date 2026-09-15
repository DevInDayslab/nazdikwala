import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../domain/catalog_item.dart';

enum CatalogFilter { all, snacks, services }

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    this.items = CatalogPreviewData.items,
    this.onAddTap,
    this.onItemTap,
    this.onAvailabilityChanged,
  });

  final List<CatalogItem> items;
  final VoidCallback? onAddTap;
  final ValueChanged<CatalogItem>? onItemTap;
  final void Function(String id, bool isAvailable)? onAvailabilityChanged;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  CatalogFilter _filter = CatalogFilter.all;
  late List<CatalogItem> _items;

  @override
  void initState() {
    super.initState();
    _items = List<CatalogItem>.of(widget.items);
  }

  @override
  void didUpdateWidget(covariant CatalogScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.items, widget.items)) {
      _items = List<CatalogItem>.of(widget.items);
    }
  }

  List<CatalogItem> get _visibleItems {
    return switch (_filter) {
      CatalogFilter.all => _items,
      CatalogFilter.snacks =>
        _items
            .where((item) => item.category == CatalogItemCategory.snacks)
            .toList(),
      CatalogFilter.services =>
        _items
            .where((item) => item.category == CatalogItemCategory.services)
            .toList(),
    };
  }

  void _setAvailability(String id, bool isAvailable) {
    if (widget.onAvailabilityChanged != null) {
      widget.onAvailabilityChanged!(id, isAvailable);
      return;
    }
    setState(() {
      _items = [
        for (final item in _items)
          if (item.id == id) item.copyWith(isAvailable: isAvailable) else item,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final visible = _visibleItems;

    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: r.screenInsets(top: r.rh(12), bottom: 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Catalog',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(28),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                  ),
                  _AddButton(onTap: widget.onAddTap),
                ],
              ),
            ),
            VGapPx(18),
            Padding(
              padding: r.screenPadding,
              child: _CatalogTabBar(
                selected: _filter,
                allCount: _items.length,
                onChanged: (filter) {
                  if (_filter == filter) return;
                  setState(() => _filter = filter);
                },
              ),
            ),
            VGapPx(18),
            Expanded(
              child: visible.isEmpty
                  ? const _EmptyCatalog()
                  : ListView.separated(
                      padding: r.screenInsets(bottom: r.rh(24)),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => VGapPx(14),
                      itemBuilder: (context, index) {
                        final item = visible[index];
                        return _CatalogItemCard(
                          item: item,
                          onTap: widget.onItemTap == null
                              ? null
                              : () => widget.onItemTap!(item),
                          onAvailabilityChanged: (value) =>
                              _setAvailability(item.id, value),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.brandOrange,
      borderRadius: BorderRadius.circular(r.rw(12)),
      child: InkWell(
        key: const Key('catalog_add_button'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(12)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(16),
            vertical: r.rh(10),
          ),
          child: Text(
            '+ Add',
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogTabBar extends StatelessWidget {
  const _CatalogTabBar({
    required this.selected,
    required this.allCount,
    required this.onChanged,
  });

  final CatalogFilter selected;
  final int allCount;
  final ValueChanged<CatalogFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _CatalogTab(
            label: 'All ($allCount)',
            isSelected: selected == CatalogFilter.all,
            onTap: () => onChanged(CatalogFilter.all),
          ),
          SizedBox(width: r.rw(24)),
          _CatalogTab(
            label: 'Snacks',
            isSelected: selected == CatalogFilter.snacks,
            onTap: () => onChanged(CatalogFilter.snacks),
          ),
          SizedBox(width: r.rw(24)),
          _CatalogTab(
            label: 'Services',
            isSelected: selected == CatalogFilter.services,
            onTap: () => onChanged(CatalogFilter.services),
          ),
        ],
      ),
    );
  }
}

class _CatalogTab extends StatelessWidget {
  const _CatalogTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Align(
        alignment: Alignment.centerLeft,
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(16),
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                  height: 1.2,
                ),
              ),
              VGapPx(8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: r.rh(3),
                width: isSelected ? r.rw(28) : 0,
                decoration: BoxDecoration(
                  color: AppColors.brandOrange,
                  borderRadius: BorderRadius.circular(r.rw(2)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogItemCard extends StatelessWidget {
  const _CatalogItemCard({
    required this.item,
    required this.onAvailabilityChanged,
    this.onTap,
  });

  final CatalogItem item;
  final ValueChanged<bool> onAvailabilityChanged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final inStock = item.isAvailable;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(r.rw(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.rw(16)),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: r.rw(10),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              r.rw(14),
              r.rh(14),
              r.rw(12),
              r.rh(14),
            ),
            child: Row(
              children: [
                _CatalogItemThumb(
                  imageUrl: item.imageUrl,
                  size: r.rw(56),
                  radius: r.rw(12),
                ),
                HGapPx(14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.25,
                        ),
                      ),
                      VGapPx(8),
                      Wrap(
                        spacing: r.rw(8),
                        runSpacing: r.rh(4),
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            item.priceLabel,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(14),
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          _StockBadge(inStock: inStock),
                        ],
                      ),
                    ],
                  ),
                ),
                HGapPx(4),
                Transform.scale(
                  scale: 0.9,
                  child: Switch.adaptive(
                    key: Key('catalog_toggle_${item.id}'),
                    value: inStock,
                    onChanged: onAvailabilityChanged,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.brandOrange,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: const Color(0xFFE5E7EB),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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

class _CatalogItemThumb extends StatelessWidget {
  const _CatalogItemThumb({
    required this.size,
    required this.radius,
    this.imageUrl,
  });

  final double size;
  final double radius;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: size, height: size, child: _buildImage(context)),
    );
  }

  Widget _buildImage(BuildContext context) {
    final url = imageUrl;
    if (url == null || url.isEmpty) {
      return const ColoredBox(color: Color(0xFFF0F1F5));
    }

    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return const ColoredBox(color: Color(0xFFF0F1F5));
        },
      );
    }

    final cache = (size * View.of(context).devicePixelRatio).round().clamp(
      1,
      4096,
    );
    return CachedNetworkImage(
      imageUrl: url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      memCacheWidth: cache,
      memCacheHeight: cache,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholder: (context, url) =>
          const ColoredBox(color: Color(0xFFF0F1F5)),
      errorWidget: (context, url, error) =>
          const ColoredBox(color: Color(0xFFF0F1F5)),
    );
  }
}

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.inStock});

  final bool inStock;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final label = inStock ? 'IN STOCK' : 'OUT OF STOCK';
    final color = inStock ? AppColors.success : AppColors.error;
    final background = inStock ? AppColors.successBg : AppColors.errorBg;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(8), vertical: r.rh(4)),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(r.rw(6)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: r.sp(10),
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
          color: color,
        ),
      ),
    );
  }
}

class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Text(
        'No items in this category',
        style: GoogleFonts.inter(
          fontSize: r.sp(14),
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
