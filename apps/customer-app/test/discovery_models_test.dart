import 'package:customer_app/features/discovery/data/discovery_models.dart';
import 'package:customer_app/features/discovery/data/vendor_ui_mapper.dart';
import 'package:customer_app/features/search/data/search_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DiscoveryVendor parses fractional distanceMeters from API', () {
    final vendor = DiscoveryVendor.fromJson({
      'id': 'vendor-1',
      'name': 'Smart Bazaar',
      'distanceMeters': 150.99786290125508,
    });

    expect(vendor.distanceMeters, 151);
  });

  test(
    'DiscoveryVendor parses matchLabel, isSponsored, and matchedProduct',
    () {
      final vendor = DiscoveryVendor.fromJson({
        'id': 'vendor-2',
        'name': 'Shiv Electronics',
        'rating': 4.8,
        'distance': '180 m',
        'isSponsored': true,
        'matchLabel': 'Exact Match',
        'matchedProduct': {
          'id': 'product-1',
          'name': 'iPhone 15',
          'priceMinor': 6999900,
          'mrpMinor': 7999900,
        },
      });

      expect(vendor.isSponsored, isTrue);
      expect(vendor.matchLabel, 'Exact Match');
      expect(vendor.matchedProduct?.id, 'product-1');
      expect(vendor.matchedProduct?.vendorId, 'vendor-2');
      expect(vendor.matchedProduct?.name, 'iPhone 15');
    },
  );

  test('SearchResult.fromDiscovery preserves vendor order and products', () {
    final discovery = DiscoveryResult(
      vendors: const [
        DiscoveryVendor(id: 'a', name: 'Alpha', isSponsored: true),
        DiscoveryVendor(id: 'b', name: 'Beta', matchLabel: 'Nearby'),
      ],
      products: [
        SearchProductHit(
          product: const DiscoveryProduct(
            id: 'p1',
            vendorId: 'a',
            name: 'Charger',
            priceMinor: 49900,
          ),
          vendor: const DiscoveryVendor(id: 'a', name: 'Alpha'),
        ),
      ],
      total: 12,
    );

    final search = SearchResult.fromDiscovery(discovery);

    expect(search.vendors.map((v) => v.id), ['a', 'b']);
    expect(search.products, hasLength(1));
    expect(search.products.first.product.name, 'Charger');
    expect(search.total, 12);
    expect(search.hasMoreShops, isTrue);
  });

  test('searchBadgeFromMatchLabel maps known labels only', () {
    expect(
      searchBadgeFromMatchLabel('Exact Match'),
      SearchResultBadgeType.exactMatch,
    );
    expect(
      searchBadgeFromMatchLabel('Top Rated Seller'),
      SearchResultBadgeType.topRatedSeller,
    );
    expect(searchBadgeFromMatchLabel('Nearby'), SearchResultBadgeType.nearby);
    expect(
      searchBadgeFromMatchLabel('Bestseller'),
      SearchResultBadgeType.bestseller,
    );
    expect(searchBadgeFromMatchLabel(null), isNull);
    expect(searchBadgeFromMatchLabel('custom'), isNull);
  });

  test('mapper uses backend matchLabel and does not invent badges', () {
    final labeled = VendorUiMapper.toSearchResultFromVendor(
      const DiscoveryVendor(
        id: 'v1',
        name: 'Fresh Mart',
        rating: 4.9,
        matchLabel: 'Top Rated Seller',
        isSponsored: true,
      ),
    );
    final unlabeled = VendorUiMapper.toSearchResultFromVendor(
      const DiscoveryVendor(id: 'v2', name: 'Local Kirana', rating: 4.9),
    );

    expect(labeled.badge, SearchResultBadgeType.topRatedSeller);
    expect(labeled.isSponsored, isTrue);
    expect(unlabeled.badge, isNull);
    expect(unlabeled.isSponsored, isFalse);
  });

  test('mapper surfaces matched product details on vendor hits', () {
    final item = VendorUiMapper.toSearchResultFromVendor(
      const DiscoveryVendor(
        id: 'v3',
        name: 'Shiv Electronics',
        rating: 4.7,
        distance: '200 m',
        matchLabel: 'Exact Match',
        matchedProduct: DiscoveryProduct(
          id: 'iphone',
          vendorId: 'v3',
          name: 'iPhone 15',
          subtitle: '128GB',
          priceMinor: 6999900,
        ),
      ),
    );

    expect(item.name, 'iPhone 15');
    expect(item.specification, '128GB');
    expect(item.price, '₹69999');
    expect(item.productId, 'iphone');
    expect(item.shopId, 'v3');
    expect(item.badge, SearchResultBadgeType.exactMatch);
  });

  test('DiscoveryQuery includes query for discovery search', () {
    final params = const DiscoveryQuery(
      lat: 23.25,
      lng: 77.41,
      radiusMeters: 5000,
      query: 'iphone',
      limit: 20,
    ).toQueryParameters();

    expect(params['lat'], 23.25);
    expect(params['lng'], 77.41);
    expect(params['radiusMeters'], 5000);
    expect(params['query'], 'iphone');
    expect(params['limit'], 20);
  });
}
