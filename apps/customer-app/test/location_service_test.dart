import 'dart:async';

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

LocationService _service({
  PermissionStatus permission = PermissionStatus.granted,
  bool serviceEnabled = true,
  Position? lastKnown,
  Future<Position> Function(LocationSettings settings)? currentPosition,
}) {
  return LocationService(
    requestPermission: () async => permission,
    isServiceEnabled: () async => serviceEnabled,
    lastKnownPosition: () async => lastKnown,
    currentPosition: currentPosition ??
        (_) async => _position(timestamp: DateTime.now()),
  );
}

void main() {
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
          throw TimeoutException('no gps', const Duration(seconds: 15)),
    );

    final position = await service.readDevicePosition();

    expect(position.latitude, 19.076);
    expect(position.longitude, 72.8777);
  });

  test('throws when permission is denied', () async {
    final service = _service(permission: PermissionStatus.denied);

    expect(
      service.readDevicePosition(),
      throwsA(isA<DeviceLocationException>()),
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
          'Could not detect your current location',
        ),
      ),
    );
  });
}
