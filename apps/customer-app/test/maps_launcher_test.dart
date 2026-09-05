import 'package:customer_app/core/utils/maps_launcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds a coordinate maps URL', () {
    expect(
      mapsSearchUri(latitude: 23.25, longitude: 77.41).toString(),
      'https://www.google.com/maps/search/?api=1&query=23.25,77.41',
    );
  });

  test('builds a query maps URL', () {
    expect(
      mapsSearchUri(query: 'Shiv Electronics, Bhopal').toString(),
      contains('Shiv%20Electronics'),
    );
  });

  test('returns null without coordinates or query', () {
    expect(mapsSearchUri(), isNull);
  });
}
