import 'package:customer_app/features/discovery/application/discovery_provider.dart';
import 'package:customer_app/features/discovery/application/discovery_radius.dart';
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
    expect(shopsDiscoveryParams.radiusMeters, kPremiumDefaultRadiusMeters);
    expect(exploreDiscoveryParams.radiusMeters, homeDiscoveryParams.radiusMeters);
    expect(kVendorProductsPreviewLimit, 10);
    expect(kSearchTabRadiusMeters, 5000);
  });

  test('home typed search uses the same 5 km search contract', () {
    const query = DiscoveryQuery(
      lat: 23.25,
      lng: 77.41,
      radiusMeters: kSearchTabRadiusMeters,
      query: 'atta',
      surface: kSearchSurface,
      limit: kDiscoveryPageLimit,
    );

    expect(query.toQueryParameters()['surface'], 'search');
    expect(query.toQueryParameters()['radiusMeters'], 5000);
    expect(query.toQueryParameters()['query'], 'atta');
    expect(identical(searchResultsProvider, searchTabResultsProvider), isTrue);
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
