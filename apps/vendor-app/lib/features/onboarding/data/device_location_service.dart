import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

class DevicePosition {
  const DevicePosition({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
}

enum LocationPermissionOutcome {
  granted,
  denied,
  permanentlyDenied,
}

/// Platform location access — wrapped for tests / substitution.
abstract class DeviceLocationService {
  Future<bool> isServiceEnabled();
  Future<LocationPermissionOutcome> requestPermission();
  Future<DevicePosition> getCurrentPosition();
  Future<String> reverseGeocode({
    required double latitude,
    required double longitude,
  });
}

class GeolocatorDeviceLocationService implements DeviceLocationService {
  @override
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermissionOutcome> requestPermission() async {
    var status = await Permission.locationWhenInUse.status;
    if (status.isGranted) {
      return LocationPermissionOutcome.granted;
    }

    status = await Permission.locationWhenInUse.request();
    if (status.isGranted) {
      return LocationPermissionOutcome.granted;
    }
    if (status.isPermanentlyDenied) {
      return LocationPermissionOutcome.permanentlyDenied;
    }
    return LocationPermissionOutcome.denied;
  }

  @override
  Future<DevicePosition> getCurrentPosition() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return DevicePosition(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
    );
  }

  @override
  Future<String> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final places = await Geocoding().placemarkFromCoordinates(
        latitude,
        longitude,
      );
      if (places.isEmpty) {
        return _coordinateFallback(latitude, longitude);
      }
      final place = places.first;
      final localityBits = <String>[
        if ((place.subLocality ?? '').trim().isNotEmpty) place.subLocality!.trim(),
        if ((place.locality ?? '').trim().isNotEmpty) place.locality!.trim(),
        if ((place.subAdministrativeArea ?? '').trim().isNotEmpty &&
            (place.locality ?? '').trim().isEmpty)
          place.subAdministrativeArea!.trim(),
      ];
      if (localityBits.isEmpty) {
        return _coordinateFallback(latitude, longitude);
      }
      return localityBits.join(', ');
    } on Exception {
      return _coordinateFallback(latitude, longitude);
    }
  }

  String _coordinateFallback(double latitude, double longitude) {
    return '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
  }
}

final deviceLocationServiceProvider = Provider<DeviceLocationService>((ref) {
  return GeolocatorDeviceLocationService();
});
