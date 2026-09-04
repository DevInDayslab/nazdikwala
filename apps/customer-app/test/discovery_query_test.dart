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
}
