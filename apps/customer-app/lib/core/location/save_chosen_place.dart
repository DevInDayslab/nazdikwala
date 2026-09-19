import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/discovery/application/discovery_provider.dart';
import '../../features/jobs/application/jobs_provider.dart';
import '../../features/onboarding/application/onboarding_provider.dart';
import 'location_provider.dart';
import 'place_geocoding_service.dart';
import 'place_suggestion.dart';

export 'location_service.dart'
    show DeviceLocationException, DeviceLocationFailure;

void saveChosenPlace(WidgetRef ref, PlaceSuggestion suggestion) {
  ref
      .read(onboardingProvider.notifier)
      .setAddress(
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
  ref.invalidate(searchTabResultsProvider);
  ref.invalidate(jobsListProvider);
}

Future<PlaceSuggestion> captureDevicePlace(WidgetRef ref) async {
  final position = await ref.read(locationServiceProvider).readDevicePosition();

  return ref
      .read(placeGeocodingServiceProvider)
      .reverse(latitude: position.latitude, longitude: position.longitude);
}
