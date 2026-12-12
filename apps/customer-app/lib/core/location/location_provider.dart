import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/discovery/application/discovery_provider.dart';
import '../../features/jobs/application/jobs_provider.dart';
import '../../features/onboarding/application/onboarding_provider.dart';
import '../config/app_config.dart';
import '../config/device_config.dart';
import '../dev/seed_location_sync.dart';
import '../network/api_client.dart';
import 'location_models.dart';
import 'location_service.dart';

final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(),
);

final geoLocationProvider =
    AsyncNotifierProvider<GeoLocationNotifier, GeoLocationState>(
      GeoLocationNotifier.new,
    );

class GeoLocationNotifier extends AsyncNotifier<GeoLocationState> {
  @override
  Future<GeoLocationState> build() => _resolve();

  Future<GeoLocationState> _resolve() async {
    final onboarding = ref.read(onboardingProvider);
    final resolved = await ref
        .read(locationServiceProvider)
        .resolveCurrentLocation(
          savedLatitude: onboarding.latitude,
          savedLongitude: onboarding.longitude,
        );
    if (DeviceConfig.syncSeedLocation && AppConfig.useApi) {
      unawaited(_syncSeedInBackground(resolved.coordinates));
    }
    return resolved;
  }

  Future<void> _syncSeedInBackground(GeoCoordinates coords) async {
    final relocated = await SeedLocationSync.maybeSync(
      ref.read(apiClientProvider),
      coords,
    );
    if (!relocated) {
      return;
    }
    ref.invalidate(discoveryResultProvider);
    ref.invalidate(discoveryCategoriesProvider);
    ref.invalidate(searchResultsProvider);
    ref.invalidate(searchTabResultsProvider);
    ref.invalidate(jobsListProvider);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = AsyncData(await _resolve());
  }
}

GeoCoordinates? _savedOnboardingCoordinates(OnboardingState onboarding) {
  if (!onboarding.hasUserChosenLocation) return null;
  return GeoCoordinates(
    latitude: onboarding.latitude!,
    longitude: onboarding.longitude!,
    source: GeoLocationSource.savedAddress,
  );
}

final currentCoordinatesProvider = Provider<GeoCoordinates>((ref) {
  final saved = _savedOnboardingCoordinates(ref.watch(onboardingProvider));
  if (saved != null) return saved;
  final location = ref.watch(geoLocationProvider);
  return location.maybeWhen(
    data: (value) => value.coordinates,
    orElse: () => GeoCoordinates.bhopal,
  );
});

/// Waits for GPS only when the user has not already chosen a place.
Future<GeoCoordinates> awaitResolvedCoordinates(Ref ref) async {
  final saved = _savedOnboardingCoordinates(ref.read(onboardingProvider));
  if (saved != null) return saved;
  final location = await ref.watch(geoLocationProvider.future);
  return location.coordinates;
}
