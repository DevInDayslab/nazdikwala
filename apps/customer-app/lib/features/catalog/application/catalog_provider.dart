import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/network/api_client.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/application/discovery_radius.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../../shops/data/shop_catalogue_mock_data.dart';
import '../../shops/data/shop_catalogue_models.dart';
import '../../shops/data/shops_models.dart';
import '../data/catalog_models.dart';
import '../data/catalog_repository_impl.dart';
import '../data/catalog_ui_mapper.dart';
import '../repository/catalog_repository.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepositoryImpl(ref.watch(apiClientProvider)),
);

final vendorStorefrontProvider =
    FutureProvider.family<VendorStorefront, String>((ref, vendorId) async {
      if (!AppConfig.useApi) {
        return const VendorStorefront(vendorKind: 'SHOP', sections: []);
      }
      await awaitResolvedCoordinates(ref);
      final coordinates = ref.watch(currentCoordinatesProvider);
      final body = await ref
          .watch(catalogRepositoryProvider)
          .getStorefront(
            vendorId,
            lat: coordinates.latitude,
            lng: coordinates.longitude,
          );
      return body;
    });

final vendorCatalogueProvider = FutureProvider.family<VendorCatalogue, String>((
  ref,
  vendorId,
) async {
  if (!AppConfig.useApi) {
    return const VendorCatalogue();
  }
  return ref.watch(catalogRepositoryProvider).getCatalogue(vendorId);
});

final vendorServicesCatalogueProvider =
    FutureProvider.family<VendorServiceCatalogue, String>((
      ref,
      vendorId,
    ) async {
      if (!AppConfig.useApi) {
        return const VendorServiceCatalogue();
      }
      return ref.watch(catalogRepositoryProvider).getVendorServices(vendorId);
    });

final productDetailProvider =
    FutureProvider.family<ProductDetailResponse, String>((
      ref,
      productId,
    ) async {
      await awaitResolvedCoordinates(ref);
      final coordinates = ref.watch(currentCoordinatesProvider);
      return ref
          .watch(catalogRepositoryProvider)
          .getProduct(
            productId,
            lat: coordinates.latitude,
            lng: coordinates.longitude,
            radiusMeters: ref.watch(premiumRadiusMetersProvider),
          );
    });

final vendorShopCatalogueProvider =
    FutureProvider.family<ShopCatalogueBundle, String>((ref, vendorId) async {
      if (!AppConfig.useApi) {
        final catalogue = ShopCatalogueMockData.forShop(vendorId);
        return ShopCatalogueBundle(shop: catalogue.shop, catalogue: catalogue);
      }
      final vendorFuture = ref.watch(vendorDetailProvider(vendorId).future);
      final storefrontFuture = ref.watch(
        vendorStorefrontProvider(vendorId).future,
      );
      final catalogueFuture = ref.watch(
        vendorCatalogueProvider(vendorId).future,
      );
      final vendor = await vendorFuture;
      final storefront = await storefrontFuture;
      final catalogue = await catalogueFuture;
      final shop = VendorUiMapper.toShopItem(vendor);

      return ShopCatalogueBundle(
        shop: shop,
        catalogue: CatalogUiMapper.toShopCatalogue(
          shop: shop,
          catalogue: catalogue,
          storefront: storefront,
        ),
      );
    });

class ShopCatalogueBundle {
  const ShopCatalogueBundle({required this.shop, required this.catalogue});

  final ShopItem shop;
  final ShopCatalogue catalogue;
}
