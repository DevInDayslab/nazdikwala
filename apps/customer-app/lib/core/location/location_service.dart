import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config/app_config.dart';
import '../config/device_config.dart';
import 'location_models.dart';

class DeviceLocationException implements Exception {
  const DeviceLocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef RequestLocationPermission = Future<PermissionStatus> Function();
typedef CheckLocationPermission = Future<PermissionStatus> Function();
typedef LocationServiceEnabledCheck = Future<bool> Function();
typedef LastKnownPosition = Future<Position?> Function();
typedef CurrentPosition = Future<Position> Function(LocationSettings settings);
typedef DevFixedLocation = GeoCoordinates? Function();

class LocationService {
  LocationService({
    RequestLocationPermission? requestPermission,
    CheckLocationPermission? checkPermission,
    LocationServiceEnabledCheck? isServiceEnabled,
    LastKnownPosition? lastKnownPosition,
    CurrentPosition? currentPosition,
    DevFixedLocation? devFixedLocation,
  })  : _requestPermission =
            requestPermission ?? _requestUsablePermission,
        _checkPermission = checkPermission ?? _readUsablePermission,
        _isServiceEnabled =
            isServiceEnabled ?? Geolocator.isLocationServiceEnabled,
        _lastKnownPosition = lastKnownPosition ??
            (() => Geolocator.getLastKnownPosition(
                  forceAndroidLocationManager: true,
                )),
        _currentPosition = currentPosition ??
            ((settings) => Geolocator.getCurrentPosition(
                  locationSettings: settings,
                )),
        _devFixedLocation = devFixedLocation ?? _deviceConfigFixed;

  final RequestLocationPermission _requestPermission;
  final CheckLocationPermission _checkPermission;
  final LocationServiceEnabledCheck _isServiceEnabled;
  final LastKnownPosition _lastKnownPosition;
  final CurrentPosition _currentPosition;
  final DevFixedLocation _devFixedLocation;

  static GeoCoordinates? _deviceConfigFixed() {
    if (!DeviceConfig.hasDevFixedLocation) {
      return null;
    }
    return GeoCoordinates(
      latitude: DeviceConfig.devFixedLat!,
      longitude: DeviceConfig.devFixedLng!,
      source: GeoLocationSource.savedAddress,
    );
  }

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

    // Mock mode: pin to DEV_FIXED so widget tests never wait on GPS.
    if (!AppConfig.useApi) {
      final fixed = _devFixedState();
      if (fixed != null) {
        return fixed;
      }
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
      return _devFixedOrBhopal(error);
    }
  }

  GeoLocationState? _devFixedState() {
    final coords = _devFixedLocation();
    if (coords == null) {
      return null;
    }
    return GeoLocationState(
      status: GeoLocationStatus.ready,
      coordinates: coords,
      message: 'Using dev fixed test location',
    );
  }

  GeoLocationState _devFixedOrBhopal(DeviceLocationException error) {
    final fixed = _devFixedState();
    if (fixed != null) {
      return fixed;
    }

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

  Future<Position> readDevicePosition() async {
    final permission = await _requestPermission();
    if (!isPermissionUsable(permission)) {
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

  Future<bool> hasUsablePermission() async {
    return isPermissionUsable(await _checkPermission());
  }

  static Future<PermissionStatus> _readUsablePermission() async {
    final whenInUse = await Permission.locationWhenInUse.status;
    if (isPermissionUsable(whenInUse)) {
      return whenInUse;
    }
    return Permission.location.status;
  }

  static Future<PermissionStatus> _requestUsablePermission() async {
    final whenInUse = await Permission.locationWhenInUse.request();
    if (isPermissionUsable(whenInUse)) {
      return whenInUse;
    }
    // Android 12+ approximate-only grants coarse, not when-in-use/fine.
    return Permission.location.request();
  }

  static bool isPermissionUsable(PermissionStatus status) =>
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
    const timeLimit = Duration(seconds: 5);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.low,
        forceLocationManager: true,
        timeLimit: timeLimit,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.low,
      timeLimit: timeLimit,
    );
  }
}
