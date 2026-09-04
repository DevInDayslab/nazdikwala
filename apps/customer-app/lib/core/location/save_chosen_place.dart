import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../features/discovery/application/discovery_provider.dart';
import '../../features/jobs/application/jobs_provider.dart';
import '../../features/onboarding/application/onboarding_provider.dart';
import 'location_provider.dart';
import 'place_geocoding_service.dart';
import 'place_suggestion.dart';

void saveChosenPlace(WidgetRef ref, PlaceSuggestion suggestion) {
  ref.read(onboardingProvider.notifier).setAddress(
        houseNumber: '',
        street: suggestion.name,
        city: suggestion.city,
        pincode: suggestion.pincode,
        addressLabel: suggestion.name,
        latitude: suggestion.latitude,
        longitude: suggestion.longitude,
      );
  invalidateLocationConsumers(ref);
}

void invalidateLocationConsumers(WidgetRef ref) {
  ref.invalidate(geoLocationProvider);
  ref.invalidate(discoveryResultProvider);
  ref.invalidate(discoveryCategoriesProvider);
  ref.invalidate(searchResultsProvider);
  ref.invalidate(jobsListProvider);
}

Future<PlaceSuggestion> captureDevicePlace(WidgetRef ref) async {
  final status = await Permission.locationWhenInUse.request();
  if (!status.isGranted) {
    throw const DeviceLocationException(
      'Allow location access to detect your area',
    );
  }

  final serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    throw const DeviceLocationException(
      'Turn on location services to detect your area',
    );
  }

  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.medium,
      timeLimit: Duration(seconds: 10),
    ),
  );

  return ref.read(placeGeocodingServiceProvider).reverse(
        latitude: position.latitude,
        longitude: position.longitude,
      );
}

class DeviceLocationException implements Exception {
  const DeviceLocationException(this.message);

  final String message;

  @override
  String toString() => message;
}
