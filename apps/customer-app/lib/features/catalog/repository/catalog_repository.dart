import '../data/catalog_models.dart';

abstract class CatalogRepository {
  Future<VendorStorefront> getStorefront(
    String vendorId, {
    double? lat,
    double? lng,
  });

  Future<VendorCatalogue> getCatalogue(
    String vendorId, {
    int limit = 50,
    String? cursor,
  });

  Future<VendorServiceCatalogue> getVendorServices(
    String vendorId, {
    int limit = 50,
    String? cursor,
  });

  Future<ProductDetailResponse> getProduct(
    String productId, {
    double? lat,
    double? lng,
    int? radiusMeters,
  });
}
