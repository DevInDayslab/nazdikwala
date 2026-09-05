import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config/device_config.dart';
import 'location_models.dart';

class DeviceLocationException implements Exception {
  const DeviceLocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef RequestLocationPermission = Future<PermissionStatus> Function();
typedef LocationServiceEnabledCheck = Future<bool> Function();
typedef LastKnownPosition = Future<Position?> Function();
typedef CurrentPosition = Future<Position> Function(LocationSettings settings);

class LocationService {
  LocationService({
    RequestLocationPermission? requestPermission,
    LocationServiceEnabledCheck? isServiceEnabled,
    LastKnownPosition? lastKnownPosition,
    CurrentPosition? currentPosition,
  })  : _requestPermission =
            requestPermission ?? _requestUsablePermission,
        _isServiceEnabled =
            isServiceEnabled ?? Geolocator.isLocationServiceEnabled,
        _lastKnownPosition = lastKnownPosition ??
            (() => Geolocator.getLastKnownPosition(
                  forceAndroidLocationManager: true,
                )),
        _currentPosition = currentPosition ??
            ((settings) => Geolocator.getCurrentPosition(
                  locationSettings: settings,
                ));

  final RequestLocationPermission _requestPermission;
  final LocationServiceEnabledCheck _isServiceEnabled;
  final LastKnownPosition _lastKnownPosition;
  final CurrentPosition _currentPosition;

  Future<GeoLocationState> resolveCurrentLocation({
    double? savedLatitude,
    double? savedLongitude,
  }) async {
    if (savedLatitude != null && savedLongitude != null) {
      return GeoLocationState(
        status: GeoLocationStatus.ready,
        coordinates: GeoCoordinates(
          latitude: savedLatitude,
          longitude: savedLongitude,
          source: GeoLocationSource.savedAddress,
        ),
        message: 'Using saved address location',
      );
    }

    if (DeviceConfig.hasDevFixedLocation) {
      return GeoLocationState(
        status: GeoLocationStatus.ready,
        coordinates: GeoCoordinates(
          latitude: DeviceConfig.devFixedLat!,
          longitude: DeviceConfig.devFixedLng!,
          source: GeoLocationSource.savedAddress,
        ),
        message: 'Using dev fixed test location',
      );
    }

    try {
      final position = await readDevicePosition();
      return GeoLocationState(
        status: GeoLocationStatus.ready,
        coordinates: GeoCoordinates(
          latitude: position.latitude,
          longitude: position.longitude,
          source: GeoLocationSource.device,
        ),
      );
    } on DeviceLocationException catch (error) {
      final denied = error.message.contains('Allow location');
      final disabled = error.message.contains('Turn on location');
      return GeoLocationState(
        status: denied
            ? GeoLocationStatus.permissionDenied
            : disabled
                ? GeoLocationStatus.serviceDisabled
                : GeoLocationStatus.unavailable,
        coordinates: GeoCoordinates.bhopal,
        message: denied
            ? 'Location permission denied. Showing Bhopal area results.'
            : disabled
                ? 'Location services are disabled. Showing Bhopal area results.'
                : 'Could not get current location. Showing Bhopal area results.',
      );
    }
  }

  Future<Position> readDevicePosition() async {
    final permission = await _requestPermission();
    if (!_permissionUsable(permission)) {
      throw const DeviceLocationException(
        'Allow location access to detect your area',
      );
    }

    final serviceEnabled = await _isServiceEnabled();
    if (!serviceEnabled) {
      throw const DeviceLocationException(
        'Turn on location services to detect your area',
      );
    }

    final lastKnown = await _lastKnownPosition();
    if (_isFreshEnough(lastKnown)) {
      return lastKnown!;
    }

    try {
      return await _currentPosition(_locationSettings());
    } on Exception {
      if (lastKnown != null) {
        return lastKnown;
      }
      throw const DeviceLocationException(
        'Could not detect your current location',
      );
    }
  }

  static Future<PermissionStatus> _requestUsablePermission() async {
    final whenInUse = await Permission.locationWhenInUse.request();
    if (_permissionUsable(whenInUse)) {
      return whenInUse;
    }
    // Android 12+ approximate-only grants coarse, not when-in-use/fine.
    return Permission.location.request();
  }

  static bool _permissionUsable(PermissionStatus status) =>
      status.isGranted || status.isLimited || status.isProvisional;

  static bool _isFreshEnough(Position? position) {
    if (position == null) {
      return false;
    }
    return DateTime.now().difference(position.timestamp) <
        const Duration(minutes: 15);
  }

  static LocationSettings _locationSettings() {
    // ponytail: Fused Location often never returns a fix on the Android
    // emulator. LocationManager consumes geo-fix / mock GPS. Switch back to
    // fused (forceLocationManager: false) if OEM devices need Play Services.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.low,
        forceLocationManager: true,
        timeLimit: const Duration(seconds: 15),
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.low,
      timeLimit: Duration(seconds: 15),
    );
  }
}
