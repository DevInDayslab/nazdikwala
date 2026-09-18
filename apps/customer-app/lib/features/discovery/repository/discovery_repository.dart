import '../data/discovery_models.dart';

abstract class DiscoveryRepository {
  Future<List<DiscoveryCategory>> listCategories({String? vendorKind});

  Future<DiscoveryResult> discover(DiscoveryQuery query);

  Future<DiscoveryVendor> getVendor(
    String vendorId, {
    double? lat,
    double? lng,
  });

  Future<DiscoveryVendor> getVendorByCode(
    String nazdikwalaId, {
    double? lat,
    double? lng,
  });

  Future<List<DiscoveryProduct>> getVendorProducts(
    String vendorId, {
    int? limit,
  });

  Future<SearchResult> search(
    String query, {
    int limit = 100,
    double? lat,
    double? lng,
    int radiusMeters = 50000,
    String? surface,
  });

  Future<List<DiscoveryTrendingTag>> trending({
    required double lat,
    required double lng,
    int radiusMeters = 5000,
  });
}
