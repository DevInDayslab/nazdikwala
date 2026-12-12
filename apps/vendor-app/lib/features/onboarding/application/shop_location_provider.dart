import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/device_location_service.dart';
import '../data/shop_location_local_store.dart';
import '../domain/shop_location.dart';

class ShopLocationNotifier extends Notifier<ShopLocationState> {
  ShopLocationLocalStore get _store => ref.read(shopLocationLocalStoreProvider);
  DeviceLocationService get _device => ref.read(deviceLocationServiceProvider);

  @override
  ShopLocationState build() {
    final saved = _store.load();
    if (saved != null) {
      return ShopLocationState(
        status: ShopLocationStatus.ready,
        location: saved,
      );
    }
    return const ShopLocationState();
  }

  /// Restores from disk if present, otherwise asks permission and detects GPS.
  Future<void> ensureDetected({bool forceRefresh = false}) async {
    if (!forceRefresh && state.hasLocation) {
      state = state.copyWith(
        status: ShopLocationStatus.ready,
        clearError: true,
      );
      return;
    }
    await detectAndStore(forceRefresh: forceRefresh);
  }

  Future<void> detectAndStore({bool forceRefresh = false}) async {
    state = state.copyWith(
      status: ShopLocationStatus.requestingPermission,
      clearError: true,
    );

    final serviceEnabled = await _device.isServiceEnabled();
    if (!serviceEnabled) {
      state = state.copyWith(
        status: ShopLocationStatus.serviceDisabled,
        errorMessage:
            'Turn on device location, or pin your shop manually on the map.',
      );
      return;
    }

    final permission = await _device.requestPermission();
    if (permission == LocationPermissionOutcome.denied) {
      state = state.copyWith(
        status: ShopLocationStatus.denied,
        errorMessage:
            'Allow location access, or select your shop pin manually.',
      );
      return;
    }
    if (permission == LocationPermissionOutcome.permanentlyDenied) {
      state = state.copyWith(
        status: ShopLocationStatus.permanentlyDenied,
        errorMessage:
            'Location is blocked in settings. Enable it, or select manually.',
      );
      return;
    }

    state = state.copyWith(status: ShopLocationStatus.detecting);

    try {
      final position = await _device.getCurrentPosition();
      final areaLabel = await _device.reverseGeocode(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      final location = ShopLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracyMeters,
        areaLabel: areaLabel,
        capturedAt: DateTime.now().toUtc(),
      );
      await _store.save(location);
      state = ShopLocationState(
        status: ShopLocationStatus.ready,
        location: location,
      );
    } on Object {
      state = state.copyWith(
        status: ShopLocationStatus.error,
        errorMessage:
            'Couldn’t detect location. Retry or select your shop pin manually.',
      );
    }
  }

  /// Retry GPS detection, or open app settings when permission is permanently blocked.
  Future<void> retryDetection() async {
    if (state.status == ShopLocationStatus.permanentlyDenied) {
      await openAppSettingsForLocation();
      return;
    }
    if (state.status == ShopLocationStatus.serviceDisabled) {
      await ref.read(locationSwitchProvider).promptEnable();
    }
    await detectAndStore(forceRefresh: true);
  }

  /// Picks up a change made in Settings, without raising another prompt.
  Future<void> recheckAfterResume() async {
    if (!state.needsLocationRecovery || state.isBusy) return;
    if (!await _device.isServiceEnabled()) return;
    if (!await ref.read(locationSwitchProvider).hasPermission()) return;
    await detectAndStore(forceRefresh: true);
  }

  /// Saves a map-picked pin when GPS / permission is unavailable.
  Future<void> setManualLocation({
    required double latitude,
    required double longitude,
  }) async {
    state = state.copyWith(
      status: ShopLocationStatus.detecting,
      clearError: true,
    );

    final areaLabel = await _device.reverseGeocode(
      latitude: latitude,
      longitude: longitude,
    );
    final location = ShopLocation(
      latitude: latitude,
      longitude: longitude,
      accuracyMeters: 0,
      areaLabel: areaLabel,
      capturedAt: DateTime.now().toUtc(),
    );
    await _store.save(location);
    state = ShopLocationState(
      status: ShopLocationStatus.ready,
      location: location,
    );
  }

  Future<void> openAppSettingsForLocation() {
    return openAppSettings();
  }
}

final shopLocationProvider =
    NotifierProvider<ShopLocationNotifier, ShopLocationState>(
      ShopLocationNotifier.new,
    );
