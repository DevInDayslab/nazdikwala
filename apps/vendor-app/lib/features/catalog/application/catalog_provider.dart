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
  @override
  Future<List<CatalogItem>> build() async {
    if (!AppConfig.useApi) {
      return List<CatalogItem>.of(CatalogPreviewData.items);
    }
    final products = await ref.watch(catalogRepositoryProvider).listProducts();
    return products.map((product) => product.toCatalogItem()).toList();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() async {
      if (!AppConfig.useApi) {
        return List<CatalogItem>.of(CatalogPreviewData.items);
      }
      final products =
          await ref.read(catalogRepositoryProvider).listProducts();
      return products.map((product) => product.toCatalogItem()).toList();
    });
  }

  List<CatalogItem> get _currentItems =>
      List<CatalogItem>.of(state.asData?.value ?? const []);

  bool _isNewCatalogItem(CatalogItem item) =>
      item.id.isEmpty || item.id.startsWith('item-');

  String? _sectionNameForCategory(CatalogItemCategory category) {
    return switch (category) {
      CatalogItemCategory.snacks => 'Snacks',
      CatalogItemCategory.dairy => 'Dairy',
      CatalogItemCategory.services => 'Services',
      CatalogItemCategory.other => 'Other',
    };
  }

  Future<CatalogItem> saveItem(CatalogItem item) async {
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
    final sectionName = _sectionNameForCategory(item.category);
    final imageUrl = await _persistImageUrl(item.imageUrl);
    VendorProduct saved;
    final isNewItem = _isNewCatalogItem(item);
    if (!isNewItem && _currentItems.any((entry) => entry.id == item.id)) {
      saved = await repository.updateProduct(
        item.id,
        {
          'name': item.name,
          'description': item.description,
          'priceMinor': priceMinor,
          'mrpMinor': priceMinor,
          'isAvailable': item.isAvailable,
          'sectionName': ?sectionName,
          'masterProductId': item.masterProductId,
          'imageUrl': ?imageUrl,
        },
      );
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
          available: item.isAvailable,
          sectionName: sectionName,
          masterProductId: item.masterProductId,
          imageUrl: imageUrl,
        ),
      );
    }

    final catalogItem = saved.toCatalogItem().copyWith(
          imageUrl: saved.imageUrl ?? imageUrl ?? item.imageUrl,
          masterProductName: item.masterProductName,
        );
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
    final uploaded = await ref.read(mediaUploadServiceProvider).uploadImage(
          filePath: imageUrl,
          purpose: 'product_image',
        );
    return uploaded.url;
  }

  Future<void> setAvailability(String id, bool isAvailable) async {
    if (!AppConfig.useApi) {
      final items = [
        for (final entry in _currentItems)
          if (entry.id == id)
            entry.copyWith(isAvailable: isAvailable)
          else
            entry,
      ];
      state = AsyncData(items);
      return;
    }

    await ref
        .read(catalogRepositoryProvider)
        .updateAvailability(id, isAvailable);
    state = AsyncData([
      for (final entry in _currentItems)
        if (entry.id == id) entry.copyWith(isAvailable: isAvailable) else entry,
    ]);
  }
}

final catalogProvider =
    AsyncNotifierProvider<CatalogNotifier, List<CatalogItem>>(
  CatalogNotifier.new,
);
