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
  List<CatalogSection> _sections = [];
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

  List<CatalogSection> get sections {
    final ordered = List<CatalogSection>.of(_sections)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final seen = ordered.map((section) => _categoryKey(section.name)).toSet();
    for (final name in mergeCatalogCategories(
      const [],
      _currentItems.map((item) => item.category),
    )) {
      final key = _categoryKey(name);
      if (seen.contains(key)) continue;
      seen.add(key);
      ordered.add(
        CatalogSection(
          id: _sectionIds[key] ?? 'local-$key',
          name: name,
          sortOrder: ordered.length,
        ),
      );
    }
    return ordered;
  }

  List<String> get categories => sections.map((section) => section.name).toList();

  void _touchState() {
    state = AsyncData(List<CatalogItem>.from(_currentItems));
  }

  bool _isNewCatalogItem(CatalogItem item) =>
      item.id.isEmpty || item.id.startsWith('item-');

  String _categoryKey(String name) => name.trim().toLowerCase();

  Future<List<CatalogItem>> _loadFromApi() async {
    final result = await ref.read(catalogRepositoryProvider).listProducts();
    _sections = [
      for (final section in result.sections)
        if (section.name.trim().isNotEmpty) section,
    ];
    _sectionIds
      ..clear()
      ..addEntries(
        _sections.map(
          (section) => MapEntry(_categoryKey(section.name), section.id),
        ),
      );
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
    _sections = [
      for (final name in mergeCatalogCategories(
        const [],
        items.map((item) => item.category),
      ))
        CatalogSection(
          id: _sectionIds[_categoryKey(name)] ?? 'local-${_categoryKey(name)}',
          name: name,
        ),
    ];
  }

  void _rememberCategory(
    String name, {
    String? sectionId,
    String? imageUrl,
    int? sortOrder,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final key = _categoryKey(trimmed);
    if (sectionId != null && sectionId.isNotEmpty) {
      _sectionIds[key] = sectionId;
    }
    final index = _sections.indexWhere(
      (section) => _categoryKey(section.name) == key,
    );
    if (index >= 0) {
      _sections[index] = _sections[index].copyWith(
        id: sectionId ?? _sections[index].id,
        imageUrl: imageUrl ?? _sections[index].imageUrl,
        sortOrder: sortOrder ?? _sections[index].sortOrder,
      );
      return;
    }
    _sections = [
      ..._sections,
      CatalogSection(
        id: sectionId ?? 'local-$key',
        name: trimmed,
        imageUrl: imageUrl,
        sortOrder: sortOrder ?? _sections.length,
      ),
    ];
  }

  Future<void> addCategory(String name, {String? imagePath}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (categories.any(
      (entry) => _categoryKey(entry) == _categoryKey(trimmed),
    )) {
      _rememberCategory(trimmed);
      _touchState();
      return;
    }

    final tempId = 'local-${DateTime.now().millisecondsSinceEpoch}';
    _rememberCategory(
      trimmed,
      sectionId: tempId,
      imageUrl: imagePath,
      sortOrder: _sections.length,
    );
    _touchState();

    if (!AppConfig.useApi) return;

    try {
      String? imageUrl;
      if (imagePath != null && imagePath.isNotEmpty) {
        imageUrl = await _persistImageUrl(imagePath);
      }
      final section = await ref
          .read(catalogRepositoryProvider)
          .createSection(trimmed, imageUrl: imageUrl);
      _sections = [
        for (final row in _sections)
          row.id == tempId ? section : row,
      ];
      _sectionIds[_categoryKey(trimmed)] = section.id;
      _touchState();
    } on Object {
      _sections = _sections.where((row) => row.id != tempId).toList();
      _sectionIds.remove(_categoryKey(trimmed));
      _touchState();
      rethrow;
    }
  }

  Future<void> reorderSections(List<String> orderedIds) async {
    if (orderedIds.isEmpty) return;
    final previous = List<CatalogSection>.of(_sections);
    final byId = {for (final section in _sections) section.id: section};
    final reordered = <CatalogSection>[];
    for (var index = 0; index < orderedIds.length; index++) {
      final id = orderedIds[index];
      final section = byId[id];
      if (section == null) continue;
      reordered.add(section.copyWith(sortOrder: index));
    }
    for (final section in _sections) {
      if (reordered.any((row) => row.id == section.id)) continue;
      reordered.add(section.copyWith(sortOrder: reordered.length));
    }
    _sections = reordered;
    _touchState();

    if (!AppConfig.useApi) return;

    final serverIds = orderedIds
        .where((id) => id.isNotEmpty && !id.startsWith('local-'))
        .toList();
    final allServerIds = _sections
        .map((section) => section.id)
        .where((id) => id.isNotEmpty && !id.startsWith('local-'))
        .toList();
    final canSync =
      serverIds.length == allServerIds.length &&
      serverIds.every(allServerIds.contains);
    if (!canSync) return;

    try {
      await ref.read(catalogRepositoryProvider).reorderSections(serverIds);
    } on Object {
      _sections = previous;
      _touchState();
      rethrow;
    }
  }

  Future<void> moveItemToCategory(String productId, String categoryName) async {
    final trimmed = categoryName.trim();
    if (trimmed.isEmpty || productId.isEmpty) return;
    final sectionId = _sectionIds[_categoryKey(trimmed)];
    final previousItems = _currentItems;
    final current = previousItems
        .where((item) => item.id == productId)
        .firstOrNull;
    if (current != null && _categoryKey(current.category) == _categoryKey(trimmed)) {
      return;
    }

    state = AsyncData([
      for (final item in previousItems)
        if (item.id == productId)
          item.copyWith(category: trimmed, catalogSectionId: sectionId)
        else
          item,
    ]);

    if (!AppConfig.useApi || current == null || current.id.startsWith('item-')) {
      return;
    }

    try {
      await ref.read(catalogRepositoryProvider).updateProduct(productId, {
        if (sectionId != null && !sectionId.startsWith('local-'))
          'catalogSectionId': sectionId
        else
          'sectionName': trimmed,
      });
    } on Object {
      state = AsyncData(previousItems);
      rethrow;
    }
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

    _sections = [
      for (final section in _sections)
        if (_categoryKey(section.name) != key) section,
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
