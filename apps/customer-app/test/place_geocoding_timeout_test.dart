import 'dart:async';
import 'dart:ui';

import 'package:customer_app/core/location/place_geocoding_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';

class _HangingGeocoding extends Fake implements Geocoding {
  @override
  Future<List<Placemark>> placemarkFromCoordinates(
    double latitude,
    double longitude, {
    Locale? locale,
  }) => Completer<List<Placemark>>().future;
}

void main() {
  testWidgets('a silent geocoder falls back to coordinates', (tester) async {
    final service = PlatformPlaceGeocodingService(
      geocoding: _HangingGeocoding(),
    );
    String? name;
    unawaited(
      service
          .reverse(latitude: 23.2599, longitude: 77.4126)
          .then((place) => name = place.name),
    );

    await tester.pump(const Duration(seconds: 9));

    expect(name, '23.2599, 77.4126');
  });
}
