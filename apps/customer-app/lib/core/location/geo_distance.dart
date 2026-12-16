import 'package:geolocator/geolocator.dart';

String formatDistanceMeters(double meters) {
  if (meters < 0) {
    return '';
  }
  // Nobody is "0 m" away; under 100 m reads as "100+ m".
  if (meters < 100) {
    return '100+ m';
  }
  if (meters < 1000) {
    return '${meters.round()} m';
  }
  final km = meters / 1000;
  if (km < 10) {
    return '${km.toStringAsFixed(1)} km';
  }
  return '${km.round()} km';
}

String distanceLabelBetween({
  required double originLatitude,
  required double originLongitude,
  double? destinationLatitude,
  double? destinationLongitude,
}) {
  if (destinationLatitude == null || destinationLongitude == null) {
    return '';
  }

  final meters = Geolocator.distanceBetween(
    originLatitude,
    originLongitude,
    destinationLatitude,
    destinationLongitude,
  );
  return formatDistanceMeters(meters);
}
