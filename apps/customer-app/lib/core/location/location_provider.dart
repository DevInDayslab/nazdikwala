import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/onboarding/application/onboarding_provider.dart';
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
    return ref.read(locationServiceProvider).resolveCurrentLocation(
      savedLatitude: onboarding.latitude,
      savedLongitude: onboarding.longitude,
    );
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
