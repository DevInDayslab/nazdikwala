import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/discovery/application/discovery_provider.dart';
import '../../features/jobs/application/jobs_provider.dart';
import '../../features/onboarding/application/onboarding_provider.dart';
import '../../features/profile/application/profile_provider.dart';
import '../../features/profile/data/profile_models.dart';
import '../config/app_config.dart';
import 'location_provider.dart';
import 'place_geocoding_service.dart';
import 'place_suggestion.dart';

export 'location_service.dart' show DeviceLocationException;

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
  _persistChosenPlace(ref, suggestion);
}

void _persistChosenPlace(WidgetRef ref, PlaceSuggestion suggestion) {
  final onboarding = ref.read(onboardingProvider);
  if (!AppConfig.useApi || !onboarding.isAuthenticated) {
    return;
  }

  final city = suggestion.city.trim().isNotEmpty
      ? suggestion.city.trim()
      : suggestion.name;
  final pincode =
      suggestion.pincode.trim().isEmpty ? '000000' : suggestion.pincode.trim();

  ref
      .read(profileRepositoryProvider)
      .createAddress(
        SavedAddress(
          id: '',
          label: 'Home',
          houseNumber: '',
          street: suggestion.name,
          city: city,
          pincode: pincode,
          isDefault: true,
          latitude: suggestion.latitude,
          longitude: suggestion.longitude,
        ),
      )
      .ignore();
}

void invalidateLocationConsumers(WidgetRef ref) {
  ref.invalidate(geoLocationProvider);
  ref.invalidate(discoveryResultProvider);
  ref.invalidate(discoveryCategoriesProvider);
  ref.invalidate(searchResultsProvider);
  ref.invalidate(jobsListProvider);
}

Future<PlaceSuggestion> captureDevicePlace(WidgetRef ref) async {
  final position =
      await ref.read(locationServiceProvider).readDevicePosition();

  return ref.read(placeGeocodingServiceProvider).reverse(
        latitude: position.latitude,
        longitude: position.longitude,
      );
}
