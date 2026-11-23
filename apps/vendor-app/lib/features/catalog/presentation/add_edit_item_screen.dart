import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/media/image_crop_spec.dart';
import '../../../core/media/picked_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../onboarding/presentation/shop_photo_crop_screen.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/domain/vendor_business_category.dart';
import '../domain/catalog_item.dart';
import '../domain/vendor_product.dart';
import 'catalog_product_image.dart';

/// Add or edit a catalogue item (local preview until product APIs exist).
class AddEditItemScreen extends StatefulWidget {
  const AddEditItemScreen({
    super.key,
    this.initialItem,
    this.categories,
    this.onSave,
    this.onBack,
    this.onPickPhoto,
    this.onSearchMaster,
    this.onEnhancePhoto,
    this.onAddCategory,
    this.categorySlug,
  });

  final CatalogItem? initialItem;
  final String? categorySlug;
  final List<String>? categories;
  final ValueChanged<CatalogItem>? onSave;
  final VoidCallback? onBack;
  final Future<void> Function(String name, {String? imagePath})? onAddCategory;

  /// Test seam for photo picking. Defaults to [ImagePicker].
  final Future<String?> Function(ImageSource source)? onPickPhoto;
  final Future<List<MasterProductHit>> Function(String query)? onSearchMaster;
  final Future<String?> Function(String localPath)? onEnhancePhoto;

  bool get isEditing => initialItem != null;

  @override
  State<AddEditItemScreen> createState() => _AddEditItemScreenState();
}

class _AddEditItemScreenState extends State<AddEditItemScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _mrpController;
  late String _category;
  late bool _isActive;
  late bool _requiresPreparation;
  List<String> _photoPaths = [];
  int _selectedPhotoIndex = 0;
  String? _masterProductId;
  String? _masterProductName;
  late final TextEditingController _masterSearchController;
  List<MasterProductHit> _masterResults = const [];
  bool _searchingMaster = false;
  bool _enhancing = false;

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _titleController = TextEditingController(text: item?.name ?? '');
    _descriptionController = TextEditingController(
      text: item?.description ?? '',
    );
    _priceController = TextEditingController(
      text: item == null || item.priceRupees == 0 ? '' : '${item.priceRupees}',
    );
    _mrpController = TextEditingController(
      text: item == null || item.displayMrpRupees == 0
          ? ''
          : '${item.displayMrpRupees}',
    );
    _category = item?.category.trim().isNotEmpty == true
        ? item!.category
        : (mergeCatalogCategories(
                widget.categories ?? CatalogPreviewData.categories,
              ).firstOrNull ??
              'Snacks');
    _isActive = item?.isAvailable ?? true;
    _requiresPreparation = item?.requiresPreparation ??
        VendorBusinessCategories.requiresPreparationDefault(widget.categorySlug);
    _masterProductId = item?.masterProductId;
    _masterProductName = item?.masterProductName;
    _photoPaths = photoUrlsForCatalogItem(item);
    _masterSearchController = TextEditingController();
    _titleController.addListener(_onFormChanged);
    _priceController.addListener(_onFormChanged);
    _mrpController.addListener(_onFormChanged);
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _titleController
      ..removeListener(_onFormChanged)
      ..dispose();
    _descriptionController.dispose();
    _priceController
      ..removeListener(_onFormChanged)
      ..dispose();
    _mrpController
      ..removeListener(_onFormChanged)
      ..dispose();
    _masterSearchController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  bool get _canSave {
    final title = _titleController.text.trim();
    final price = int.tryParse(_priceController.text.trim());
    final mrp = int.tryParse(_mrpController.text.trim());
    return title.isNotEmpty &&
        price != null &&
        price >= 0 &&
        (mrp == null || mrp >= price);
  }

  void _save() {
    if (!_canSave) return;

    final price = int.parse(_priceController.text.trim());
    final mrp = int.tryParse(_mrpController.text.trim()) ?? price;
    final existing = widget.initialItem;
    final item = CatalogItem(
      id: existing?.id ?? 'item-${DateTime.now().millisecondsSinceEpoch}',
      name: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      priceLabel: '₹$price',
      category: _category,
      isAvailable: _isActive,
      imageUrl: _photoPaths.isNotEmpty
          ? _photoPaths.first
          : existing?.imageUrl,
      galleryImageUrls: _photoPaths,
      masterProductId: _masterProductId,
      masterProductName: _masterProductName,
      mrpRupees: mrp,
      requiresPreparation: _requiresPreparation,
    );

    if (widget.onSave != null) {
      widget.onSave!(item);
      return;
    }
    Navigator.of(context).pop(item);
  }

  String get _productDisplayName {
    final title = _titleController.text.trim();
    if (title.isNotEmpty) return title;
    return widget.initialItem?.name ?? 'Item';
  }

  Future<void> _openPhotoPicker({int? replaceIndex}) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.r.radiusXl),
        ),
      ),
      builder: (context) {
        final r = context.r;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(8), r.rw(8), r.rh(12)),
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
                VGapPx(16),
                Padding(
                  padding: r.screenPadding,
                  child: Text(
                    'Product photo',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w800,
                      color: AppColors.vendorDark,
                    ),
                  ),
                ),
                VGapPx(8),
                ListTile(
                  key: const Key('item_photo_gallery'),
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.vendorDark,
                  ),
                  title: Text(
                    'Choose from gallery',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w600,
                      color: AppColors.vendorDark,
                    ),
                  ),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
                ListTile(
                  key: const Key('item_photo_camera'),
                  leading: const Icon(
                    Icons.photo_camera_outlined,
                    color: AppColors.vendorDark,
                  ),
                  title: Text(
                    'Take a photo',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w600,
                      color: AppColors.vendorDark,
                    ),
                  ),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || source == null) return;

    final path = widget.onPickPhoto != null
        ? await widget.onPickPhoto!(source)
        : await _pickAndImportPhoto(source);

    if (!mounted || path == null) return;
    setState(() {
      if (replaceIndex != null && replaceIndex < _photoPaths.length) {
        _photoPaths[replaceIndex] = path;
        _selectedPhotoIndex = replaceIndex;
        return;
      }
      if (_photoPaths.length >= kMaxCatalogProductPhotos) return;
      _photoPaths = [..._photoPaths, path];
      _selectedPhotoIndex = _photoPaths.length - 1;
    });
  }

  Future<String?> _pickAndImportPhoto(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        requestFullMetadata: false,
      );
      if (picked == null) return null;
      final imported = await importPickedImage(picked.path);
      if (!mounted) return null;
      final cropped = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => ShopPhotoCropScreen(
            sourcePath: imported,
            spec: ImageCropSpec.catalogProduct,
          ),
        ),
      );
      return cropped;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
      return null;
    }
  }

  List<String> get _availableCategories => mergeCatalogCategories(
    widget.categories ?? CatalogPreviewData.categories,
    [if (_category.trim().isNotEmpty) _category],
  );

  Future<void> _openCategoryPicker() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.r.radiusXl),
        ),
      ),
      builder: (context) {
        final r = context.r;
        final categories = _availableCategories;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(8), r.rw(8), r.rh(12)),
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
                VGapPx(16),
                Padding(
                  padding: r.screenPadding,
                  child: Text(
                    'Category',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w800,
                      color: AppColors.vendorDark,
                    ),
                  ),
                ),
                VGapPx(8),
                for (final category in categories)
                  ListTile(
                    key: Key('item_category_$category'),
                    title: Text(
                      category,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w600,
                        color: AppColors.vendorDark,
                      ),
                    ),
                    trailing: category == _category
                        ? Icon(
                            LucideIcons.check,
                            size: r.sp(18),
                            color: AppColors.brandOrange,
                          )
                        : null,
                    onTap: () => Navigator.pop(context, category),
                  ),
                ListTile(
                  key: const Key('item_category_add'),
                  leading: Icon(
                    LucideIcons.plus,
                    size: r.sp(18),
                    color: AppColors.brandOrange,
                  ),
                  title: Text(
                    'Add category',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w600,
                      color: AppColors.brandOrange,
                    ),
                  ),
                  onTap: () => Navigator.pop(context, '__add__'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || selected == null) return;
    if (selected == '__add__') {
      await _addCategoryFromPicker();
      return;
    }
    setState(() => _category = selected);
  }

  Future<void> _addCategoryFromPicker() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _ItemCategoryNameDialog(),
    );
    if (!mounted || name == null) return;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (widget.onAddCategory != null) {
      await widget.onAddCategory!(trimmed);
      if (!mounted) return;
    }
    setState(() => _category = trimmed);
  }

  Future<void> _searchMaster() async {
    final query = _masterSearchController.text.trim();
    final search = widget.onSearchMaster;
    if (search == null || query.isEmpty) return;
    setState(() => _searchingMaster = true);
    try {
      final results = await search(query);
      if (!mounted) return;
      setState(() {
        _masterResults = results;
        _searchingMaster = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _searchingMaster = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  void _attachMaster(MasterProductHit hit) {
    setState(() {
      _masterProductId = hit.id;
      _masterProductName = hit.displayName;
      _masterResults = const [];
      if (_titleController.text.trim().isEmpty) {
        _titleController.text = hit.name;
      }
      if (hit.suggestedMrpMinor != null) {
        final rupees = (hit.suggestedMrpMinor! / 100).round();
        if (_priceController.text.trim().isEmpty) {
          _priceController.text = '$rupees';
        }
        if (_mrpController.text.trim().isEmpty) {
          _mrpController.text = '$rupees';
        }
      }
    });
  }

  Future<void> _enhancePhoto() async {
    if (_photoPaths.isEmpty || _enhancing) return;
    final index = _selectedPhotoIndex.clamp(0, _photoPaths.length - 1);
    final path = _photoPaths[index];
    final enhance = widget.onEnhancePhoto;
    if (enhance == null) return;
    setState(() => _enhancing = true);
    try {
      final next = await enhance(path);
      if (!mounted) return;
      if (next != null && next.isNotEmpty) {
        setState(() => _photoPaths[index] = next);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _enhancing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final title = widget.isEditing ? 'Edit Item' : 'Add Item';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(16),
                  r.rh(8),
                  r.rw(16),
                  r.rh(8),
                ),
                child: Row(
                  children: [
                    _BackButton(onTap: _handleBack),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(18),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    SizedBox(width: r.rw(40)),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: r.screenInsets(top: r.rh(8), bottom: r.rh(24)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ProductPhotoGallery(
                        productName: _productDisplayName,
                        photoPaths: _photoPaths,
                        selectedIndex: _selectedPhotoIndex,
                        onSelect: (index) =>
                            setState(() => _selectedPhotoIndex = index),
                        onAddPhoto: _photoPaths.length >= kMaxCatalogProductPhotos
                            ? null
                            : () => _openPhotoPicker(),
                        onEditPhoto: _photoPaths.isEmpty
                            ? null
                            : () => _openPhotoPicker(
                                replaceIndex: _selectedPhotoIndex.clamp(
                                  0,
                                  _photoPaths.length - 1,
                                ),
                              ),
                        onTapEmpty: () => _openPhotoPicker(),
                        enhancing: _enhancing,
                        onEnhance:
                            widget.onEnhancePhoto == null ||
                                _photoPaths.isEmpty
                            ? null
                            : _enhancePhoto,
                      ),
                      VGapPx(22),
                      Text(
                        'BASIC DETAILS',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: AppColors.textMuted,
                        ),
                      ),
                      VGapPx(10),
                      _SectionCard(
                        children: [
                          _LabeledField(
                            fieldKey: const Key('item_title_field'),
                            label: 'TITLE',
                            controller: _titleController,
                            hintText: 'Item name',
                            textCapitalization: TextCapitalization.words,
                          ),
                          VGapPx(16),
                          _LabeledField(
                            fieldKey: const Key('item_description_field'),
                            label: 'DESCRIPTION',
                            controller: _descriptionController,
                            hintText: 'Short description',
                            maxLines: 2,
                            textCapitalization: TextCapitalization.sentences,
                          ),
                        ],
                      ),
                      if (widget.onSearchMaster != null) ...[
                        VGapPx(22),
                        Text(
                          'MASTER CATALOGUE',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(11),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: AppColors.textMuted,
                          ),
                        ),
                        VGapPx(10),
                        _SectionCard(
                          children: [
                            if (_masterProductName != null) ...[
                              Text(
                                'Linked: $_masterProductName',
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(13),
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.vendorDark,
                                ),
                              ),
                              VGapPx(8),
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _masterProductId = null;
                                    _masterProductName = null;
                                  });
                                },
                                child: const Text('Unlink'),
                              ),
                              VGapPx(8),
                            ],
                            TextField(
                              key: const Key('master_product_search_field'),
                              controller: _masterSearchController,
                              textInputAction: TextInputAction.search,
                              onSubmitted: (_) => _searchMaster(),
                              decoration: InputDecoration(
                                hintText: 'Search master products',
                                suffixIcon: IconButton(
                                  onPressed: _searchingMaster
                                      ? null
                                      : _searchMaster,
                                  icon: _searchingMaster
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(LucideIcons.search),
                                ),
                              ),
                            ),
                            if (_masterResults.isNotEmpty) ...[
                              VGapPx(8),
                              for (final hit in _masterResults.take(8))
                                ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(hit.displayName),
                                  onTap: () => _attachMaster(hit),
                                ),
                            ],
                          ],
                        ),
                      ],
                      VGapPx(22),
                      Text(
                        'PRICING & INVENTORY',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: AppColors.textMuted,
                        ),
                      ),
                      VGapPx(10),
                      _SectionCard(
                        children: [
                          _PriceRow(
                            label: 'Selling price (₹)',
                            controller: _priceController,
                            fieldKey: const Key('item_price_field'),
                          ),
                          VGapPx(4),
                          const Divider(height: 1, color: AppColors.border),
                          _PriceRow(
                            label: 'MRP (₹)',
                            controller: _mrpController,
                            fieldKey: const Key('item_mrp_field'),
                          ),
                          VGapPx(4),
                          const Divider(height: 1, color: AppColors.border),
                          _CategoryRow(
                            category: _category,
                            onTap: _openCategoryPicker,
                          ),
                          const Divider(height: 1, color: AppColors.border),
                          _ToggleRow(
                            label: 'Requires preparation',
                            subtitle:
                                'Turn off for ready-to-ship items like furniture or electronics',
                            value: _requiresPreparation,
                            toggleKey: const Key('item_requires_preparation_toggle'),
                            onChanged: (value) {
                              setState(() => _requiresPreparation = value);
                            },
                          ),
                          const Divider(height: 1, color: AppColors.border),
                          _ActiveRow(
                            isActive: _isActive,
                            onChanged: (value) {
                              setState(() => _isActive = value);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: r.screenInsets(top: r.rh(8), bottom: r.rh(16)),
                child: SizedBox(
                  width: double.infinity,
                  height: r.buttonHeight,
                  child: ElevatedButton(
                    key: const Key('save_item_button'),
                    onPressed: _canSave ? _save : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.vendorDark,
                      disabledBackgroundColor: AppColors.vendorDark.withValues(
                        alpha: 0.45,
                      ),
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white.withValues(
                        alpha: 0.6,
                      ),
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(r.radiusMd),
                      ),
                      textStyle: GoogleFonts.inter(
                        fontSize: r.sp(16),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('Save Item'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: const Color(0xFFEEF0F4),
      shape: const CircleBorder(),
      child: InkWell(
        key: const Key('add_edit_item_back'),
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: r.rw(40),
          height: r.rw(40),
          child: Icon(
            LucideIcons.chevronLeft,
            size: r.sp(22),
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _ProductPhotoGallery extends ConsumerWidget {
  const _ProductPhotoGallery({
    required this.productName,
    required this.photoPaths,
    required this.selectedIndex,
    required this.onSelect,
    required this.onTapEmpty,
    this.onAddPhoto,
    this.onEditPhoto,
    this.onEnhance,
    this.enhancing = false,
  });

  final String productName;
  final List<String> photoPaths;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onTapEmpty;
  final VoidCallback? onAddPhoto;
  final VoidCallback? onEditPhoto;
  final VoidCallback? onEnhance;
  final bool enhancing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(18));
    final hasPhotos = photoPaths.isNotEmpty;
    final safeIndex = hasPhotos
        ? selectedIndex.clamp(0, photoPaths.length - 1)
        : 0;
    final activeUrl = hasPhotos ? photoPaths[safeIndex] : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: const Color(0xFFF3F4F7),
          borderRadius: radius,
          child: InkWell(
            key: const Key('item_photo_picker'),
            onTap: hasPhotos ? null : onTapEmpty,
            borderRadius: radius,
            child: Ink(
              height: r.rh(168),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F7),
                borderRadius: radius,
                border: Border.all(color: AppColors.border),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasPhotos)
                    CatalogProductImageFill(
                      name: productName,
                      imageUrl: activeUrl,
                      borderRadius: radius,
                    )
                  else
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.camera,
                          size: r.sp(28),
                          color: AppColors.textMuted,
                        ),
                        VGapPx(12),
                        Text(
                          'Tap to upload product photo',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(14),
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        VGapPx(4),
                        Text(
                          'AI Camera or Gallery · up to $kMaxCatalogProductPhotos',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  if (onEditPhoto != null)
                    Positioned(
                      top: r.rh(10),
                      right: r.rw(10),
                      child: _PhotoOverlayButton(
                        key: const Key('item_photo_edit'),
                        icon: LucideIcons.pencil,
                        onTap: onEditPhoto!,
                      ),
                    ),
                  if (onAddPhoto != null)
                    Positioned(
                      bottom: r.rh(10),
                      right: r.rw(10),
                      child: _PhotoOverlayButton(
                        key: const Key('item_photo_add'),
                        icon: LucideIcons.plus,
                        onTap: onAddPhoto!,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (photoPaths.length > 1) ...[
          VGapPx(10),
          SizedBox(
            height: r.rh(56),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photoPaths.length,
              separatorBuilder: (_, _) => HGapPx(8),
              itemBuilder: (context, index) {
                final selected = index == safeIndex;
                return GestureDetector(
                  onTap: () => onSelect(index),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(r.rw(10)),
                      border: Border.all(
                        color: selected
                            ? AppColors.brandOrange
                            : AppColors.border,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: CatalogProductImage(
                      name: productName,
                      imageUrl: photoPaths[index],
                      size: r.rw(54),
                      radius: r.rw(9),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        if (onEnhance != null) ...[
          VGapPx(8),
          TextButton(
            onPressed: enhancing ? null : onEnhance,
            child: Text(enhancing ? 'Enhancing…' : 'Enhance with AI'),
          ),
        ],
      ],
    );
  }
}

class _PhotoOverlayButton extends StatelessWidget {
  const _PhotoOverlayButton({
    super.key,
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: EdgeInsets.all(r.rw(8)),
          child: Icon(icon, size: r.sp(18), color: Colors.white),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(16), r.rw(16), r.rh(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(16)),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(10),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.controller,
    this.fieldKey,
    this.hintText,
    this.maxLines = 1,
    this.textCapitalization = TextCapitalization.none,
  });

  final Key? fieldKey;
  final String label;
  final TextEditingController controller;
  final String? hintText;
  final int maxLines;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(10.5),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: AppColors.textMuted,
          ),
        ),
        VGapPx(8),
        TextField(
          key: fieldKey,
          controller: controller,
          maxLines: maxLines,
          textCapitalization: textCapitalization,
          style: GoogleFonts.inter(
            fontSize: r.sp(15),
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            height: 1.3,
          ),
          decoration: InputDecoration(
            hintText: hintText,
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
        ),
      ],
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.controller,
    required this.label,
    required this.fieldKey,
  });

  final TextEditingController controller;
  final String label;
  final Key fieldKey;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: r.rh(6)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          SizedBox(
            width: r.rw(88),
            child: TextField(
              key: fieldKey,
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.right,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              style: GoogleFonts.inter(
                fontSize: r.sp(15),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: '0',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.onTap});

  final String category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return InkWell(
      key: const Key('item_category_row'),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: r.rh(14)),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Category',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Text(
              category,
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            HGapPx(4),
            Icon(
              LucideIcons.chevronRight,
              size: r.sp(16),
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.toggleKey,
  });

  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Key? toggleKey;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.only(top: r.rh(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  VGapPx(4),
                  Text(
                    subtitle!,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Switch.adaptive(
            key: toggleKey,
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.brandOrange,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFE5E7EB),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }
}

class _ActiveRow extends StatelessWidget {
  const _ActiveRow({required this.isActive, required this.onChanged});

  final bool isActive;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return _ToggleRow(
      label: 'Item is Active',
      value: isActive,
      toggleKey: const Key('item_active_toggle'),
      onChanged: onChanged,
    );
  }
}

class _ItemCategoryNameDialog extends StatefulWidget {
  const _ItemCategoryNameDialog();

  @override
  State<_ItemCategoryNameDialog> createState() =>
      _ItemCategoryNameDialogState();
}

class _ItemCategoryNameDialogState extends State<_ItemCategoryNameDialog> {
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
        key: const Key('item_category_name_field'),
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
        TextButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }
}
