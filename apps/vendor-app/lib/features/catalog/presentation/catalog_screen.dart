import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/media/image_crop_spec.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/data/shop_photo_picker_service.dart';
import '../../onboarding/presentation/shop_photo_crop_screen.dart';
import '../domain/catalog_item.dart';
import '../domain/vendor_product.dart';
import 'catalog_product_image.dart';

class CatalogCategoryPayload {
  const CatalogCategoryPayload({required this.name, this.imagePath});
  final String name;
  final String? imagePath;
}

class CatalogItemDragData {
  const CatalogItemDragData(this.itemId);
  final String itemId;
}

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    this.items = CatalogPreviewData.items,
    this.categories,
    this.sections,
    this.onAddTap,
    this.onItemTap,
    this.onAvailabilityChanged,
    this.onAddCategory,
    this.onDeleteCategory,
    this.onReorderSections,
    this.onMoveItemToCategory,
  });

  final List<CatalogItem> items;
  final List<String>? categories;
  final List<CatalogSection>? sections;
  final VoidCallback? onAddTap;
  final ValueChanged<CatalogItem>? onItemTap;
  final void Function(String id, bool isAvailable)? onAvailabilityChanged;
  final Future<void> Function(String name, {String? imagePath})? onAddCategory;
  final Future<void> Function(String name)? onDeleteCategory;
  final Future<void> Function(List<String> orderedSectionIds)? onReorderSections;
  final Future<void> Function(String itemId, String categoryName)?
      onMoveItemToCategory;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  String? _selectedCategory;
  late List<CatalogItem> _items;
  List<String> _extraCategories = const [];
  final _tabBarKey = GlobalKey<_CatalogTabBarState>();
  String? _itemDragTargetCategory;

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

  List<CatalogSection> get _sectionTabs {
    final fromWidget = widget.sections;
    if (fromWidget != null && fromWidget.isNotEmpty) {
      return fromWidget;
    }
    final names = mergeCatalogCategories([
      ...?widget.categories,
      ..._extraCategories,
    ], _items.map((item) => item.category));
    return [
      for (var i = 0; i < names.length; i++)
        CatalogSection(id: 'local-tab-$i', name: names[i], sortOrder: i),
    ];
  }

  List<String> get _categories => _sectionTabs.map((section) => section.name).toList();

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

  Future<void> _reorderSections(String fromId, String toId) async {
    if (fromId == toId) return;
    final tabs = _sectionTabs;
    final ids = tabs.map((section) => section.id).toList();
    final from = ids.indexOf(fromId);
    final to = ids.indexOf(toId);
    if (from < 0 || to < 0) return;
    final next = [...ids]..removeAt(from)..insert(to, fromId);
    try {
      if (widget.onReorderSections != null) {
        await widget.onReorderSections!(next);
      } else {
        final names = [
          for (final id in next)
            tabs.firstWhere((section) => section.id == id).name,
        ];
        setState(() => _extraCategories = names);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  void _onItemDragHover(String? categoryName) {
    if (categoryName == null) {
      if (_itemDragTargetCategory != null) {
        setState(() => _itemDragTargetCategory = null);
      }
      return;
    }
    if (_itemDragTargetCategory == categoryName) return;
    setState(() {
      _itemDragTargetCategory = categoryName;
      _selectedCategory = categoryName;
    });
    _tabBarKey.currentState?.focusCategory(categoryName);
  }

  Future<void> _onItemDragEnd(String itemId) async {
    final target = _itemDragTargetCategory;
    setState(() => _itemDragTargetCategory = null);
    if (target == null) return;
    final item = _items.where((row) => row.id == itemId).firstOrNull;
    if (item == null) return;
    if (item.category.trim().toLowerCase() == target.toLowerCase()) return;
    await _moveItemToCategory(itemId, target);
  }

  Future<void> _moveItemToCategory(String itemId, String categoryName) async {
    if (widget.onMoveItemToCategory != null) {
      try {
        await widget.onMoveItemToCategory!(itemId, categoryName);
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
      return;
    }
    setState(() {
      _items = [
        for (final item in _items)
          if (item.id == itemId) item.copyWith(category: categoryName) else item,
      ];
    });
  }

  Future<void> _addCategory() async {
    final payload = await showModalBottomSheet<CatalogCategoryPayload>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _CategoryNameSheet(),
    );
    if (!mounted || payload == null) return;
    final trimmed = payload.name.trim();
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
        await widget.onAddCategory!(
          trimmed,
          imagePath: payload.imagePath,
        );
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
                key: _tabBarKey,
                selected: _selectedCategory,
                allCount: _items.length,
                sections: _sectionTabs,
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
                onReorderSections: widget.onReorderSections == null
                    ? null
                    : _reorderSections,
                onDropItem: _moveItemToCategory,
                onItemDragHover: _onItemDragHover,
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
                          draggable: _sectionTabs.isNotEmpty,
                          onDragEnd: () => _onItemDragEnd(item.id),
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

class _CatalogTabBar extends StatefulWidget {
  const _CatalogTabBar({
    super.key,
    required this.selected,
    required this.allCount,
    required this.sections,
    required this.onSelectAll,
    required this.onSelectCategory,
    required this.onAddCategory,
    required this.onDeleteCategory,
    required this.onReorderSections,
    required this.onDropItem,
    required this.onItemDragHover,
  });

  final String? selected;
  final int allCount;
  final List<CatalogSection> sections;
  final VoidCallback onSelectAll;
  final ValueChanged<String> onSelectCategory;
  final VoidCallback onAddCategory;
  final ValueChanged<String> onDeleteCategory;
  final Future<void> Function(String fromId, String toId)? onReorderSections;
  final Future<void> Function(String itemId, String categoryName) onDropItem;
  final ValueChanged<String?> onItemDragHover;

  @override
  State<_CatalogTabBar> createState() => _CatalogTabBarState();
}

class _CatalogTabBarState extends State<_CatalogTabBar> {
  final _scrollController = ScrollController();
  final _tabKeys = <String, GlobalKey>{};

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey _keyFor(String name) => _tabKeys.putIfAbsent(name, GlobalKey.new);

  void focusCategory(String name) {
    final context = _tabKeys[name]?.currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: 0.45,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _CatalogTab(
            key: const Key('catalog_tab_all'),
            label: 'All (${widget.allCount})',
            isSelected: widget.selected == null,
            onTap: widget.onSelectAll,
            onDropItem: widget.onDropItem,
            onItemDragHover: widget.onItemDragHover,
          ),
          for (final section in widget.sections) ...[
            SizedBox(width: r.rw(8)),
            _CatalogTab(
              key: _keyFor(section.name),
              sectionId: section.id,
              label: section.name,
              imageUrl: section.imageUrl,
              isSelected: widget.selected == section.name,
              onTap: () => widget.onSelectCategory(section.name),
              onDeleteCategory: widget.onDeleteCategory,
              onReorderSections: widget.onReorderSections,
              onDropItem: widget.onDropItem,
              onItemDragHover: widget.onItemDragHover,
            ),
          ],
          SizedBox(width: r.rw(8)),
          _AddCategoryTab(onTap: widget.onAddCategory),
        ],
      ),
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
      child: Container(
        height: r.rh(36),
        width: r.rh(36),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.rw(999)),
          border: Border.all(
            color: AppColors.brandOrange.withValues(alpha: 0.55),
            width: 1.25,
          ),
        ),
        child: Icon(
          LucideIcons.plus,
          size: r.sp(18),
          color: AppColors.brandOrange,
        ),
      ),
    );
  }
}

class _CategoryNameSheet extends StatefulWidget {
  const _CategoryNameSheet();

  @override
  State<_CategoryNameSheet> createState() => _CategoryNameSheetState();
}

class _CategoryNameSheetState extends State<_CategoryNameSheet> {
  final _controller = TextEditingController();
  String? _imagePath;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(
      context,
      CatalogCategoryPayload(name: name, imagePath: _imagePath),
    );
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (picked == null || !mounted) return;
      final imported = await importPickedImage(picked.path);
      if (!mounted) return;
      final cropped = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => ShopPhotoCropScreen(
            sourcePath: imported,
            spec: ImageCropSpec.catalogSection,
          ),
        ),
      );
      if (!mounted || cropped == null) return;
      setState(() => _imagePath = cropped);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(r.radiusXl),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              r.rw(20),
              r.rh(8),
              r.rw(20),
              r.rh(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: r.rw(36),
                    height: r.rh(4),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(r.rw(999)),
                    ),
                  ),
                ),
                VGapPx(18),
                Text(
                  'New category',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(18),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(6),
                Text(
                  'Customers see categories in this order on your store.',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                VGapPx(20),
                Center(
                  child: InkWell(
                    key: const Key('catalog_category_photo_button'),
                    onTap: _pickPhoto,
                    borderRadius: BorderRadius.circular(r.rw(16)),
                    child: Column(
                      children: [
                        CatalogProductImage(
                          name: _controller.text.trim().isEmpty
                              ? 'Section'
                              : _controller.text.trim(),
                          imageUrl: _imagePath,
                          size: r.rw(88),
                          radius: r.rw(16),
                        ),
                        VGapPx(8),
                        Text(
                          'Section photo (optional)',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                VGapPx(20),
                Text(
                  'CATEGORY NAME',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(10.5),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: AppColors.textMuted,
                  ),
                ),
                VGapPx(8),
                TextField(
                  key: const Key('catalog_category_name_field'),
                  controller: _controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. Beverages',
                    hintStyle: GoogleFonts.inter(
                      fontSize: r.sp(15),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: r.rw(12),
                      vertical: r.rh(12),
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(r.rw(12)),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(r.rw(12)),
                      borderSide: const BorderSide(
                        color: AppColors.vendorDark,
                        width: 1.3,
                      ),
                    ),
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                VGapPx(22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.border),
                          padding: EdgeInsets.symmetric(vertical: r.rh(14)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(r.rw(12)),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(14),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    HGapPx(12),
                    Expanded(
                      child: Material(
                        color: AppColors.brandOrange,
                        borderRadius: BorderRadius.circular(r.rw(12)),
                        child: InkWell(
                          key: const Key('catalog_add_category_confirm'),
                          onTap: _submit,
                          borderRadius: BorderRadius.circular(r.rw(12)),
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: r.rh(14)),
                            child: Center(
                              child: Text(
                                'Add category',
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(14),
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogTab extends StatelessWidget {
  const _CatalogTab({
    super.key,
    this.sectionId,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.imageUrl,
    this.onDeleteCategory,
    this.onReorderSections,
    required this.onDropItem,
    required this.onItemDragHover,
  });

  final String? sectionId;
  final String label;
  final String? imageUrl;
  final bool isSelected;
  final VoidCallback onTap;
  final ValueChanged<String>? onDeleteCategory;
  final Future<void> Function(String fromId, String toId)? onReorderSections;
  final Future<void> Function(String itemId, String categoryName) onDropItem;
  final ValueChanged<String?> onItemDragHover;

  Widget _chipBody(BuildContext context, {bool dragging = false}) {
    final r = context.r;
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      height: r.rh(36),
      padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.brandOrange.withValues(alpha: 0.14)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(999)),
        border: Border.all(
          color: isSelected
              ? AppColors.brandOrange
              : AppColors.border.withValues(alpha: 0.85),
          width: isSelected ? 1.5 : 1,
        ),
      ),
      alignment: Alignment.center,
      child: Opacity(
        opacity: dragging ? 0.92 : 1,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasImage) ...[
              CatalogProductImage(
                name: label,
                imageUrl: imageUrl,
                size: r.rw(22),
                radius: r.rw(11),
              ),
              HGapPx(6),
            ],
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: r.rw(128)),
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected
                      ? AppColors.brandOrange
                      : AppColors.textSecondary,
                  height: 1.1,
                ),
              ),
            ),
            if (onDeleteCategory != null &&
                onReorderSections != null &&
                isSelected) ...[
              HGapPx(4),
              GestureDetector(
                onTap: () => onDeleteCategory!(label),
                behavior: HitTestBehavior.opaque,
                child: Icon(
                  LucideIcons.x,
                  size: r.sp(14),
                  color: AppColors.brandOrange,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final chip = _chipBody(context);
    final canReorder = sectionId != null && onReorderSections != null;

    final core = GestureDetector(
      onTap: onTap,
      onLongPress: canReorder || onDeleteCategory == null
          ? null
          : () => onDeleteCategory!(label),
      behavior: HitTestBehavior.opaque,
      child: chip,
    );

    final id = sectionId;
    Widget tab = core;
    if (id != null && onReorderSections != null) {
      final grip = core;
      tab = LongPressDraggable<String>(
        data: id,
        delay: const Duration(milliseconds: 180),
        hapticFeedbackOnStart: true,
        onDragStarted: () => HapticFeedback.mediumImpact(),
        feedback: Material(
          color: Colors.transparent,
          child: _chipBody(context, dragging: true),
        ),
        childWhenDragging: Opacity(opacity: 0.35, child: grip),
        child: grip,
      );
      final draggableTab = tab;
      tab = DragTarget<String>(
        onWillAcceptWithDetails: (details) => details.data != id,
        onAcceptWithDetails: (details) {
          onReorderSections!(details.data, id);
        },
        builder: (context, candidate, rejected) {
          final highlight = candidate.isNotEmpty;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r.rw(999)),
              boxShadow: highlight
                  ? [
                      BoxShadow(
                        color: AppColors.brandOrange.withValues(alpha: 0.35),
                        blurRadius: r.rw(8),
                      ),
                    ]
                  : null,
            ),
            child: draggableTab,
          );
        },
      );
    }

    if (!label.startsWith('All')) {
      final dropChild = tab;
      tab = DragTarget<CatalogItemDragData>(
        onWillAcceptWithDetails: (details) => details.data.itemId.isNotEmpty,
        onMove: (_) => onItemDragHover(label),
        onLeave: (_) => onItemDragHover(null),
        onAcceptWithDetails: (details) {
          onItemDragHover(null);
          onDropItem(details.data.itemId, label);
        },
        builder: (context, candidate, rejected) {
          final highlight = candidate.isNotEmpty;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r.rw(999)),
              border: highlight
                  ? Border.all(color: AppColors.brandOrange, width: 2)
                  : null,
            ),
            child: dropChild,
          );
        },
      );
    }

    return tab;
  }
}

class _CatalogItemCard extends StatelessWidget {
  const _CatalogItemCard({
    required this.item,
    required this.onAvailabilityChanged,
    this.onTap,
    this.draggable = false,
    this.onDragEnd,
  });

  final CatalogItem item;
  final ValueChanged<bool> onAvailabilityChanged;
  final VoidCallback? onTap;
  final bool draggable;
  final VoidCallback? onDragEnd;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final inStock = item.isAvailable;

    final card = Material(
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
                CatalogProductImage(
                  name: item.name,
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

    if (!draggable) return card;

    final cardWidth = MediaQuery.sizeOf(context).width - r.rw(48);

    return LongPressDraggable<CatalogItemDragData>(
      data: CatalogItemDragData(item.id),
      delay: const Duration(milliseconds: 180),
      hapticFeedbackOnStart: true,
      onDragStarted: () => HapticFeedback.mediumImpact(),
      onDragEnd: (_) => onDragEnd?.call(),
      onDraggableCanceled: (_, _) => onDragEnd?.call(),
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Opacity(
          opacity: 0.94,
          child: SizedBox(width: cardWidth, child: card),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.42, child: card),
      child: card,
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
