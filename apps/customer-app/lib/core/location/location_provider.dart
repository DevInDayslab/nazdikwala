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
    final resolved = await ref.read(locationServiceProvider).resolveCurrentLocation(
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
    ref.invalidate(jobsListProvider);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = AsyncData(await _resolve());
  }
}

final currentCoordinatesProvider = Provider<GeoCoordinates>((ref) {
  final location = ref.watch(geoLocationProvider);
  return location.maybeWhen(
    data: (value) => value.coordinates,
    orElse: () => GeoCoordinates.bhopal,
  );
});
