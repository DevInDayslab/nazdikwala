import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config/device_config.dart';
import 'location_models.dart';

class LocationService {
  Future<GeoLocationState> resolveCurrentLocation({
    double? savedLatitude,
    double? savedLongitude,
  }) async {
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

    final permission = await Permission.locationWhenInUse.request();
    if (!permission.isGranted) {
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

      return const GeoLocationState(
        status: GeoLocationStatus.permissionDenied,
        coordinates: GeoCoordinates.bhopal,
        message: 'Location permission denied. Showing Bhopal area results.',
      );
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (savedLatitude != null && savedLongitude != null) {
        return GeoLocationState(
          status: GeoLocationStatus.ready,
          coordinates: GeoCoordinates(
            latitude: savedLatitude,
            longitude: savedLongitude,
            source: GeoLocationSource.savedAddress,
          ),
        );
      }

      return const GeoLocationState(
        status: GeoLocationStatus.serviceDisabled,
        coordinates: GeoCoordinates.bhopal,
        message: 'Location services are disabled. Showing Bhopal area results.',
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      return GeoLocationState(
        status: GeoLocationStatus.ready,
        coordinates: GeoCoordinates(
          latitude: position.latitude,
          longitude: position.longitude,
          source: GeoLocationSource.device,
        ),
      );
    } catch (_) {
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

      return const GeoLocationState(
        status: GeoLocationStatus.unavailable,
        coordinates: GeoCoordinates.bhopal,
        message: 'Could not get current location. Showing Bhopal area results.',
      );
    }
  }
}
