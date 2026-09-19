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

  test('builds a shop location query from name and address', () {
    expect(
      mapsLocationQuery(
        name: 'Saksham Store',
        address: '12 Market Road',
        locality: 'Bhopal',
      ),
      'Saksham Store, 12 Market Road, Bhopal',
    );
  });

  test('omits blank shop location parts', () {
    expect(
      mapsLocationQuery(name: 'Saksham Store', address: '  '),
      'Saksham Store',
    );
    expect(mapsLocationQuery(), isNull);
  });
}
