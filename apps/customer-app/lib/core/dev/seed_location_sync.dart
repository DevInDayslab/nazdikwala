import '../config/app_config.dart';
import '../config/device_config.dart';
import '../location/location_models.dart';
import '../network/api_client.dart';

abstract final class SeedLocationSync {
  static double? _lastSyncedLat;
  static double? _lastSyncedLng;

  static Future<bool> maybeSync(
    ApiClient apiClient,
    GeoCoordinates coords,
  ) async {
    if (!AppConfig.useApi || !DeviceConfig.syncSeedLocation) {
      return false;
    }

    if (coords.source == GeoLocationSource.fallback) {
      return false;
    }

    if (_isNearLastSync(coords.latitude, coords.longitude)) {
      return false;
    }

    try {
      await apiClient.postJson(
        '/v1/dev/relocate-vendors',
        body: {
          'lat': coords.latitude,
          'lng': coords.longitude,
        },
      );
      _lastSyncedLat = coords.latitude;
      _lastSyncedLng = coords.longitude;
      return true;
    } on Object {
      return false;
    }
  }

  static bool _isNearLastSync(double lat, double lng) {
    if (_lastSyncedLat == null || _lastSyncedLng == null) {
      return false;
    }

    const thresholdDegrees = 0.001;
    final latDelta = lat - _lastSyncedLat!;
    final lngDelta = lng - _lastSyncedLng!;
    return latDelta * latDelta + lngDelta * lngDelta <
        thresholdDegrees * thresholdDegrees;
  }
}
