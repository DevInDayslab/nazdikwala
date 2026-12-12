import 'dart:async';

import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/location/location_models.dart';
import 'package:customer_app/core/location/location_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

Position _position({
  required DateTime timestamp,
  double latitude = 23.2599,
  double longitude = 77.4126,
}) {
  return Position(
    latitude: latitude,
    longitude: longitude,
    timestamp: timestamp,
    accuracy: 8,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

const _devFixed = GeoCoordinates(
  latitude: 22.7196,
  longitude: 75.8577,
  source: GeoLocationSource.savedAddress,
);

LocationService _service({
  PermissionStatus permission = PermissionStatus.granted,
  Position? lastKnown,
  Future<Position> Function(LocationSettings settings)? currentPosition,
  GeoCoordinates? Function()? devFixedLocation,
}) {
  return LocationService(
    requestPermission: () async => permission,
    lastKnownPosition: () async => lastKnown,
    currentPosition:
        currentPosition ?? (_) async => _position(timestamp: DateTime.now()),
    devFixedLocation: devFixedLocation,
  );
}

void main() {
  setUp(() {
    AppConfig.useApiOverride = true;
  });
  tearDown(() {
    AppConfig.useApiOverride = null;
  });

  test('uses a fresh last-known fix without waiting for GPS', () async {
    final fresh = _position(
      timestamp: DateTime.now().subtract(const Duration(minutes: 2)),
      latitude: 28.6139,
      longitude: 77.209,
    );
    var askedGps = false;
    final service = _service(
      lastKnown: fresh,
      currentPosition: (_) async {
        askedGps = true;
        throw Exception('should not be called');
      },
    );

    final position = await service.readDevicePosition();

    expect(askedGps, isFalse);
    expect(position.latitude, 28.6139);
    expect(position.longitude, 77.209);
  });

  test('falls back to last-known when GPS times out', () async {
    final stale = _position(
      timestamp: DateTime.now().subtract(const Duration(hours: 3)),
      latitude: 19.076,
      longitude: 72.8777,
    );
    final service = _service(
      lastKnown: stale,
      currentPosition: (_) async =>
          throw TimeoutException('no gps', const Duration(seconds: 5)),
    );

    final position = await service.readDevicePosition();

    expect(position.latitude, 19.076);
    expect(position.longitude, 72.8777);
  });

  test('throws when permission is denied', () async {
    final service = _service(permission: PermissionStatus.denied);

    expect(
      service.readDevicePosition(),
      throwsA(
        isA<DeviceLocationException>().having(
          (error) => error.failure,
          'failure',
          DeviceLocationFailure.permissionDenied,
        ),
      ),
    );
  });

  test('throws when GPS never returns a fix', () async {
    final service = _service(
      lastKnown: null,
      currentPosition: (_) async => throw Exception('timeout'),
    );

    expect(
      service.readDevicePosition(),
      throwsA(
        isA<DeviceLocationException>().having(
          (error) => error.message,
          'message',
          'Could not detect your location. Try again or choose manually.',
        ),
      ),
    );
  });

  test('API mode prefers GPS over DEV_FIXED', () async {
    final service = _service(
      lastKnown: null,
      currentPosition: (_) async => _position(
        timestamp: DateTime.now(),
        latitude: 28.6139,
        longitude: 77.209,
      ),
      devFixedLocation: () => _devFixed,
    );

    final resolved = await service.resolveCurrentLocation();

    expect(resolved.coordinates.latitude, 28.6139);
    expect(resolved.coordinates.longitude, 77.209);
    expect(resolved.coordinates.source, GeoLocationSource.device);
  });

  test('API mode falls back to DEV_FIXED when permission is denied', () async {
    final service = _service(
      permission: PermissionStatus.denied,
      lastKnown: null,
      currentPosition: (_) async => throw Exception('should not be called'),
      devFixedLocation: () => _devFixed,
    );

    final resolved = await service.resolveCurrentLocation();

    expect(resolved.coordinates.latitude, _devFixed.latitude);
    expect(resolved.coordinates.longitude, _devFixed.longitude);
    expect(resolved.message, 'Using dev fixed test location');
  });

  test('API mode falls back to DEV_FIXED when GPS times out', () async {
    final service = _service(
      lastKnown: null,
      currentPosition: (_) async =>
          throw TimeoutException('no gps', const Duration(seconds: 5)),
      devFixedLocation: () => _devFixed,
    );

    final resolved = await service.resolveCurrentLocation();

    expect(resolved.coordinates.latitude, _devFixed.latitude);
    expect(resolved.coordinates.longitude, _devFixed.longitude);
    expect(resolved.message, 'Using dev fixed test location');
  });

  test('hasUsablePermission reads status without requesting', () async {
    var requested = false;
    final service = LocationService(
      requestPermission: () async {
        requested = true;
        return PermissionStatus.denied;
      },
      checkPermission: () async => PermissionStatus.granted,
      lastKnownPosition: () async => null,
      currentPosition: (_) async => throw Exception('unused'),
    );

    expect(await service.hasUsablePermission(), isTrue);
    expect(requested, isFalse);
  });

  test('GPS request uses a 10 second timeLimit', () async {
    Duration? timeLimit;
    final service = _service(
      lastKnown: null,
      currentPosition: (settings) async {
        timeLimit = settings.timeLimit;
        return _position(timestamp: DateTime.now());
      },
    );

    await service.readDevicePosition();

    expect(timeLimit, const Duration(seconds: 10));
  });

  test('maps disabled GPS to a service-disabled failure', () async {
    final service = _service(
      lastKnown: null,
      currentPosition: (_) async =>
          throw const LocationServiceDisabledException(),
    );

    expect(
      service.readDevicePosition(),
      throwsA(
        isA<DeviceLocationException>().having(
          (error) => error.failure,
          'failure',
          DeviceLocationFailure.serviceDisabled,
        ),
      ),
    );
  });
}
