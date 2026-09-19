import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../domain/catalog_item.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    this.items = CatalogPreviewData.items,
    this.categories,
    this.onAddTap,
    this.onItemTap,
    this.onAvailabilityChanged,
    this.onAddCategory,
    this.onDeleteCategory,
  });

  final List<CatalogItem> items;
  final List<String>? categories;
  final VoidCallback? onAddTap;
  final ValueChanged<CatalogItem>? onItemTap;
  final void Function(String id, bool isAvailable)? onAvailabilityChanged;
  final Future<void> Function(String name)? onAddCategory;
  final Future<void> Function(String name)? onDeleteCategory;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  String? _selectedCategory;
  late List<CatalogItem> _items;
  List<String> _extraCategories = const [];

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

  List<String> get _categories => mergeCatalogCategories([
    ...?widget.categories,
    ..._extraCategories,
  ], _items.map((item) => item.category));

  List<CatalogItem> get _visibleItems {
    final selected = _selectedCategory;
    if (selected == null) return _items;
    return _items
        .where(
          (item) =>
              item.category.trim().toLowerCase() == selected.toLowerCase(),
        )
        .toList();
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

  Future<void> _addCategory() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _CategoryNameDialog(),
    );
    if (!mounted || name == null) return;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final existing = _categories
        .where((entry) => entry.toLowerCase() == trimmed.toLowerCase())
        .firstOrNull;
    if (existing != null) {
      setState(() => _selectedCategory = existing);
      return;
    }
    try {
      if (widget.onAddCategory != null) {
        await widget.onAddCategory!(trimmed);
        if (!mounted) return;
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
      return;
    }
    setState(() {
      _extraCategories = mergeCatalogCategories(_extraCategories, [trimmed]);
      _selectedCategory = trimmed;
    });
  }

  Future<void> _deleteCategory(String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete $name?'),
        content: const Text(
          'Items stay in All. You can recategorize them later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('catalog_delete_category_confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      if (widget.onDeleteCategory != null) {
        await widget.onDeleteCategory!(name);
        if (!mounted) return;
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
      return;
    }
    setState(() {
      _extraCategories = [
        for (final entry in _extraCategories)
          if (entry.toLowerCase() != name.toLowerCase()) entry,
      ];
      _items = [
        for (final item in _items)
          if (item.category.trim().toLowerCase() == name.toLowerCase())
            item.copyWith(category: '', clearCatalogSection: true)
          else
            item,
      ];
      if (_selectedCategory?.toLowerCase() == name.toLowerCase()) {
        _selectedCategory = null;
      }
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
                selected: _selectedCategory,
                allCount: _items.length,
                categories: _categories,
                onSelectAll: () {
                  if (_selectedCategory == null) return;
                  setState(() => _selectedCategory = null);
                },
                onSelectCategory: (name) {
                  if (_selectedCategory == name) return;
                  setState(() => _selectedCategory = name);
                },
                onAddCategory: _addCategory,
                onDeleteCategory: _deleteCategory,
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
    required this.categories,
    required this.onSelectAll,
    required this.onSelectCategory,
    required this.onAddCategory,
    required this.onDeleteCategory,
  });

  final String? selected;
  final int allCount;
  final List<String> categories;
  final VoidCallback onSelectAll;
  final ValueChanged<String> onSelectCategory;
  final VoidCallback onAddCategory;
  final ValueChanged<String> onDeleteCategory;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _CatalogTab(
                  key: const Key('catalog_tab_all'),
                  label: 'All ($allCount)',
                  isSelected: selected == null,
                  onTap: onSelectAll,
                ),
                for (final category in categories) ...[
                  SizedBox(width: r.rw(16)),
                  _CatalogTab(
                    key: Key('catalog_tab_$category'),
                    label: category,
                    isSelected: selected == category,
                    onTap: () => onSelectCategory(category),
                    onLongPress: () => onDeleteCategory(category),
                  ),
                ],
              ],
            ),
          ),
        ),
        _AddCategoryTab(onTap: onAddCategory),
      ],
    );
  }
}

class _AddCategoryTab extends StatelessWidget {
  const _AddCategoryTab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      key: const Key('catalog_add_category_button'),
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.fromLTRB(r.rw(4), r.rh(4), r.rw(8), r.rh(8)),
        child: Icon(
          LucideIcons.plus,
          size: r.sp(18),
          color: AppColors.brandOrange,
        ),
      ),
    );
  }
}

class _CategoryNameDialog extends StatefulWidget {
  const _CategoryNameDialog();

  @override
  State<_CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends State<_CategoryNameDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New category'),
      content: TextField(
        key: const Key('catalog_category_name_field'),
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'e.g. Beverages'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const Key('catalog_add_category_confirm'),
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class _CatalogTab extends StatelessWidget {
  const _CatalogTab({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.onLongPress,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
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
      placeholder: (context, url) => const ColoredBox(color: Color(0xFFF0F1F5)),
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
