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

  test('explore discovery params stay wider than home', () {
    expect(exploreDiscoveryParams.radiusMeters, 50000);
    expect(exploreDiscoveryParams.limit, kDiscoveryPageLimit);
    expect(homeDiscoveryParams.limit, kDiscoveryPageLimit);
    expect(shopsDiscoveryParams.limit, kDiscoveryPageLimit);
    expect(homeDiscoveryParams.radiusMeters, lessThan(exploreDiscoveryParams.radiusMeters));
    expect(kVendorProductsPreviewLimit, 10);
    expect(kSearchRadiusMeters, 50000);
    expect(kSearchPageLimit, 20);
    expect(kSearchPageLimit, lessThan(kDiscoveryPageLimit));
  });
}
