import 'package:customer_app/core/location/geo_distance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats distances under one kilometre in metres', () {
    expect(formatDistanceMeters(450), '450 m');
    expect(formatDistanceMeters(0), '0 m');
  });

  test('formats distances of one kilometre and above in km', () {
    expect(formatDistanceMeters(1400), '1.4 km');
    expect(formatDistanceMeters(10500), '11 km');
  });

  test('hides chips when destination coordinates are missing', () {
    expect(
      distanceLabelBetween(
        originLatitude: 23.2599,
        originLongitude: 77.4126,
      ),
      '',
    );
  });
}
