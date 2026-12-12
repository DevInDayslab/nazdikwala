import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config/app_config.dart';
import '../config/device_config.dart';
import 'location_models.dart';

enum DeviceLocationFailure { permissionDenied, serviceDisabled, unavailable }

class DeviceLocationException implements Exception {
  const DeviceLocationException(
    this.message, {
    this.failure = DeviceLocationFailure.unavailable,
  });

  final String message;
  final DeviceLocationFailure failure;

  @override
  String toString() => message;
}

typedef RequestLocationPermission = Future<PermissionStatus> Function();
typedef CheckLocationPermission = Future<PermissionStatus> Function();
typedef LastKnownPosition = Future<Position?> Function();
typedef CurrentPosition = Future<Position> Function(LocationSettings settings);
typedef DevFixedLocation = GeoCoordinates? Function();

class LocationService {
  LocationService({
    RequestLocationPermission? requestPermission,
    CheckLocationPermission? checkPermission,
    LastKnownPosition? lastKnownPosition,
    CurrentPosition? currentPosition,
    DevFixedLocation? devFixedLocation,
  }) : _requestPermission = requestPermission ?? _requestUsablePermission,
       _checkPermission = checkPermission ?? _readUsablePermission,
       _lastKnownPosition =
           lastKnownPosition ?? (() => Geolocator.getLastKnownPosition()),
       _currentPosition =
           currentPosition ??
           ((settings) =>
               Geolocator.getCurrentPosition(locationSettings: settings)),
       _devFixedLocation = devFixedLocation ?? _deviceConfigFixed;

  final RequestLocationPermission _requestPermission;
  final CheckLocationPermission _checkPermission;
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

    final denied = error.failure == DeviceLocationFailure.permissionDenied;
    final disabled = error.failure == DeviceLocationFailure.serviceDisabled;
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
        failure: DeviceLocationFailure.permissionDenied,
      );
    }

    // ponytail: skip isLocationServiceEnabled — geolocator's fused check uses an
    // empty LocationSettingsRequest and false-negatives on OEM phones. Fused
    // getCurrentPosition shows the system "Turn on location" dialog if GPS is off.
    final lastKnown = await _lastKnownPosition();
    if (_isFreshEnough(lastKnown)) {
      return lastKnown!;
    }

    try {
      return await _currentPosition(_locationSettings());
    } on LocationServiceDisabledException {
      throw const DeviceLocationException(
        'Turn on location services to detect your area',
        failure: DeviceLocationFailure.serviceDisabled,
      );
    } on Exception {
      if (lastKnown != null) {
        return lastKnown;
      }
      throw const DeviceLocationException(
        'Could not detect your location. Try again or choose manually.',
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
    // ponytail: fused (not LocationManager) so OEM phones get a fix and Play
    // Services can prompt to enable GPS. Emulator: adb emu geo fix / DEV_FIXED.
    const timeLimit = Duration(seconds: 10);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: timeLimit,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.medium,
      timeLimit: timeLimit,
    );
  }
}
