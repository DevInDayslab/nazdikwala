import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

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

enum LocationPermissionOutcome { granted, denied, permanentlyDenied }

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

  // Geolocator rather than permission_handler: the latter only shows the iOS
  // prompt when a Podfile macro is set, and reports "blocked" otherwise.
  @override
  Future<LocationPermissionOutcome> requestPermission() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationPermissionOutcome.granted,
      LocationPermission.deniedForever =>
        LocationPermissionOutcome.permanentlyDenied,
      _ => LocationPermissionOutcome.denied,
    };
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
        if ((place.subLocality ?? '').trim().isNotEmpty)
          place.subLocality!.trim(),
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

/// Turning device location on, separate from reading a position.
class LocationSwitch {
  const LocationSwitch();

  /// Android shows the system "turn on location" dialog over the app. iOS has
  /// no such dialog, so it can only send the user to Settings.
  Future<void> promptEnable() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      await Geolocator.openLocationSettings();
      return;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      await Geolocator.openLocationSettings();
      return;
    }
    try {
      // Asking for a fix while location is off raises the dialog.
      await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 20),
        ),
      );
    } on Object {
      // Declined or timed out; the card keeps showing the recovery actions.
    }
  }

  Future<bool> hasPermission() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }
}

final locationSwitchProvider = Provider<LocationSwitch>(
  (ref) => const LocationSwitch(),
);
