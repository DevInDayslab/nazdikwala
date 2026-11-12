import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/media_upload_service.dart';
import '../data/catalog_repository_impl.dart';
import '../domain/catalog_item.dart';
import '../domain/vendor_product.dart';

final catalogRepositoryProvider = Provider<CatalogRepositoryImpl>(
  (ref) => CatalogRepositoryImpl(ref.watch(apiClientProvider)),
);

class CatalogNotifier extends AsyncNotifier<List<CatalogItem>> {
  List<String> _extraCategories = [];
  final Map<String, String> _sectionIds = {};

  @override
  Future<List<CatalogItem>> build() async {
    if (!AppConfig.useApi) {
      _rememberPreviewSections(CatalogPreviewData.items);
      return List<CatalogItem>.of(CatalogPreviewData.items);
    }
    return _loadFromApi();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() async {
      if (!AppConfig.useApi) {
        _rememberPreviewSections(_currentItems);
        return _currentItems.isEmpty
            ? List<CatalogItem>.of(CatalogPreviewData.items)
            : _currentItems;
      }
      return _loadFromApi();
    });
  }

  List<CatalogItem> get _currentItems =>
      List<CatalogItem>.of(state.asData?.value ?? const []);

  List<String> get categories => mergeCatalogCategories(
    _extraCategories,
    _currentItems.map((item) => item.category),
  );

  bool _isNewCatalogItem(CatalogItem item) =>
      item.id.isEmpty || item.id.startsWith('item-');

  String _categoryKey(String name) => name.trim().toLowerCase();

  Future<List<CatalogItem>> _loadFromApi() async {
    final result = await ref.read(catalogRepositoryProvider).listProducts();
    _sectionIds
      ..clear()
      ..addEntries(
        result.sections
            .where((section) => section.name.trim().isNotEmpty)
            .map((section) => MapEntry(_categoryKey(section.name), section.id)),
      );
    _extraCategories = [
      for (final section in result.sections)
        if (section.name.trim().isNotEmpty) section.name.trim(),
    ];
    return result.products.map((product) => product.toCatalogItem()).toList();
  }

  void _rememberPreviewSections(List<CatalogItem> items) {
    _sectionIds
      ..clear()
      ..addEntries([
        for (final item in items)
          if (item.catalogSectionId != null && item.category.trim().isNotEmpty)
            MapEntry(_categoryKey(item.category), item.catalogSectionId!),
      ]);
    _extraCategories = mergeCatalogCategories(
      const [],
      items.map((item) => item.category),
    );
  }

  void _rememberCategory(String name, {String? sectionId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _extraCategories = mergeCatalogCategories(_extraCategories, [trimmed]);
    if (sectionId != null && sectionId.isNotEmpty) {
      _sectionIds[_categoryKey(trimmed)] = sectionId;
    }
  }

  Future<void> addCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (categories.any(
      (entry) => _categoryKey(entry) == _categoryKey(trimmed),
    )) {
      _rememberCategory(trimmed);
      state = AsyncData(_currentItems);
      return;
    }

    if (AppConfig.useApi) {
      final section = await ref
          .read(catalogRepositoryProvider)
          .createSection(trimmed);
      _rememberCategory(section.name, sectionId: section.id);
    } else {
      _rememberCategory(trimmed, sectionId: 'local-${_categoryKey(trimmed)}');
    }
    state = AsyncData(_currentItems);
  }

  Future<void> deleteCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final key = _categoryKey(trimmed);
    final sectionId = _sectionIds[key];

    if (AppConfig.useApi &&
        sectionId != null &&
        !sectionId.startsWith('local-')) {
      await ref.read(catalogRepositoryProvider).deleteSection(sectionId);
    }

    _extraCategories = [
      for (final entry in _extraCategories)
        if (_categoryKey(entry) != key) entry,
    ];
    _sectionIds.remove(key);
    state = AsyncData([
      for (final item in _currentItems)
        if (_categoryKey(item.category) == key)
          item.copyWith(category: '', clearCatalogSection: true)
        else
          item,
    ]);
  }

  Future<CatalogItem> saveItem(CatalogItem item) async {
    final sectionName = item.category.trim();
    if (sectionName.isNotEmpty) {
      _rememberCategory(sectionName, sectionId: item.catalogSectionId);
    }

    if (!AppConfig.useApi) {
      final items = _currentItems;
      final index = items.indexWhere((entry) => entry.id == item.id);
      if (index >= 0) {
        items[index] = item;
      } else {
        items.insert(0, item);
      }
      state = AsyncData(items);
      return item;
    }

    final repository = ref.read(catalogRepositoryProvider);
    final priceMinor = item.priceRupees * 100;
    final mrpMinor = item.displayMrpRupees * 100;
    final gallery = await _persistPhotoUrls(
      item.galleryImageUrls.isNotEmpty
          ? item.galleryImageUrls
          : photoUrlsForCatalogItem(item),
    );
    final imageUrl = gallery.isNotEmpty ? gallery.first : null;
    VendorProduct saved;
    final isNewItem = _isNewCatalogItem(item);
    if (!isNewItem && _currentItems.any((entry) => entry.id == item.id)) {
      saved = await repository.updateProduct(item.id, {
        'name': item.name,
        'description': item.description,
        'priceMinor': priceMinor,
        'mrpMinor': mrpMinor,
        'isAvailable': item.isAvailable,
        'sectionName': sectionName,
        'masterProductId': item.masterProductId,
        'imageUrl': ?imageUrl,
        if (gallery.isNotEmpty) 'galleryImageUrls': gallery,
        'requiresPreparation': item.requiresPreparation,
      });
    } else {
      saved = await repository.createProduct(
        VendorProduct(
          id: item.id,
          name: item.name,
          description: item.description,
          priceMinor: priceMinor,
          isAvailable: item.isAvailable,
        ).toCreateBody(
          title: item.name,
          description: item.description,
          priceMinor: priceMinor,
          mrpMinor: mrpMinor,
          available: item.isAvailable,
          sectionName: sectionName.isEmpty ? null : sectionName,
          masterProductId: item.masterProductId,
          imageUrl: imageUrl,
          galleryImageUrls: gallery,
          requiresPreparation: item.requiresPreparation,
        ),
      );
    }

    final catalogItem = saved.toCatalogItem().copyWith(
      imageUrl: saved.imageUrl ?? imageUrl ?? item.imageUrl,
      galleryImageUrls: saved.galleryImageUrls.isNotEmpty
          ? saved.galleryImageUrls
          : gallery,
      masterProductName: item.masterProductName,
      category: saved.categoryName?.trim().isNotEmpty == true
          ? saved.categoryName!.trim()
          : sectionName,
    );
    if (catalogItem.category.isNotEmpty) {
      _rememberCategory(
        catalogItem.category,
        sectionId: catalogItem.catalogSectionId,
      );
    }
    final items = _currentItems;
    final index = items.indexWhere((entry) => entry.id == item.id);
    if (index >= 0) {
      items[index] = catalogItem;
    } else {
      items.insert(0, catalogItem);
    }
    state = AsyncData(items);
    return catalogItem;
  }

  Future<List<String>> _persistPhotoUrls(List<String> urls) async {
    final out = <String>[];
    for (final url in urls.take(kMaxCatalogProductPhotos)) {
      final persisted = await _persistImageUrl(url);
      if (persisted != null && persisted.isNotEmpty) {
        out.add(persisted);
      }
    }
    return out;
  }

  Future<String?> _persistImageUrl(String? imageUrl) async {
    if (imageUrl == null || imageUrl.isEmpty) return null;
    if (imageUrl.startsWith('assets/')) return null;
    final mediaIndex = imageUrl.indexOf('/v1/');
    if (mediaIndex >= 0) {
      return imageUrl.substring(mediaIndex);
    }
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return imageUrl;
    }
    final file = File(imageUrl);
    if (!await file.exists()) return null;
    final uploaded = await ref
        .read(mediaUploadServiceProvider)
        .uploadImage(filePath: imageUrl, purpose: 'product_image');
    return uploaded.url;
  }

  Future<void> setAvailability(String id, bool isAvailable) async {
    final previousItems = _currentItems;
    state = AsyncData([
      for (final entry in previousItems)
        if (entry.id == id) entry.copyWith(isAvailable: isAvailable) else entry,
    ]);
    if (!AppConfig.useApi) return;

    try {
      await ref
          .read(catalogRepositoryProvider)
          .updateAvailability(id, isAvailable);
    } on Object {
      state = AsyncData(previousItems);
      rethrow;
    }
  }
}

final catalogProvider =
    AsyncNotifierProvider<CatalogNotifier, List<CatalogItem>>(
      CatalogNotifier.new,
    );
