import 'package:customer_app/features/discovery/application/discovery_provider.dart';
import 'package:customer_app/features/discovery/data/discovery_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DiscoveryQuery sends lateNight=true', () {
    const query = DiscoveryQuery(
      lat: 23.25,
      lng: 77.41,
      lateNight: true,
    );

    expect(query.toQueryParameters()['lateNight'], isTrue);
  });

  test('search tab explore stays in the 5 km locality', () {
    expect(exploreDiscoveryParams.radiusMeters, kSearchTabRadiusMeters);
    expect(exploreDiscoveryParams.surface, kSearchSurface);
    expect(exploreDiscoveryParams.limit, kDiscoveryPageLimit);
    expect(homeDiscoveryParams.limit, kDiscoveryPageLimit);
    expect(shopsDiscoveryParams.limit, kDiscoveryPageLimit);
    expect(exploreDiscoveryParams.radiusMeters, homeDiscoveryParams.radiusMeters);
    expect(kVendorProductsPreviewLimit, 10);
    expect(kSearchRadiusMeters, 50000);
    expect(kSearchTabRadiusMeters, 5000);
    expect(kSearchPageLimit, 20);
    expect(kSearchPageLimit, lessThan(kDiscoveryPageLimit));
  });

  test('search tab discovery query sends surface=search', () {
    const query = DiscoveryQuery(
      lat: 23.25,
      lng: 77.41,
      radiusMeters: kSearchTabRadiusMeters,
      surface: kSearchSurface,
    );

    expect(query.toQueryParameters()['surface'], 'search');
    expect(query.toQueryParameters()['radiusMeters'], 5000);
  });
}
