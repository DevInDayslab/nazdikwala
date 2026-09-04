import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/core/storage/local_preferences.dart';
import 'package:vendor_app/features/onboarding/application/shop_location_provider.dart';
import 'package:vendor_app/features/onboarding/data/device_location_service.dart';
import 'package:vendor_app/features/onboarding/data/shop_location_local_store.dart';
import 'package:vendor_app/features/onboarding/domain/shop_location.dart';

class _FakeDeviceLocationService implements DeviceLocationService {
  _FakeDeviceLocationService({
    this.serviceEnabled = true,
    this.permission = LocationPermissionOutcome.granted,
    this.position = const DevicePosition(
      latitude: 23.2332,
      longitude: 77.4343,
      accuracyMeters: 12,
    ),
    this.areaLabel = 'MP Nagar Zone 2, Bhopal',
    this.throwOnPosition = false,
  });

  bool serviceEnabled;
  LocationPermissionOutcome permission;
  DevicePosition position;
  String areaLabel;
  bool throwOnPosition;
  int requestCount = 0;
  int positionCount = 0;

  @override
  Future<bool> isServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermissionOutcome> requestPermission() async {
    requestCount++;
    return permission;
  }

  @override
  Future<DevicePosition> getCurrentPosition() async {
    positionCount++;
    if (throwOnPosition) {
      throw Exception('gps failed');
    }
    return position;
  }

  @override
  Future<String> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    return areaLabel;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> createContainer({
    required DeviceLocationService device,
    Map<String, Object> initialPrefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(Map<String, Object>.from(initialPrefs));
    final prefs = await SharedPreferences.getInstance();
    return ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        deviceLocationServiceProvider.overrideWithValue(device),
      ],
    );
  }

  test('detectAndStore requests permission, saves GPS, and marks ready',
      () async {
    final device = _FakeDeviceLocationService();
    final container = await createContainer(device: device);
    addTearDown(container.dispose);

    await container.read(shopLocationProvider.notifier).detectAndStore();

    final state = container.read(shopLocationProvider);
    expect(device.requestCount, 1);
    expect(device.positionCount, 1);
    expect(state.status, ShopLocationStatus.ready);
    expect(state.location?.areaLabel, 'MP Nagar Zone 2, Bhopal');
    expect(state.location?.accuracyMeters, 12);

    final restored = container.read(shopLocationLocalStoreProvider).load();
    expect(restored?.latitude, 23.2332);
    expect(restored?.longitude, 77.4343);
  });

  test('denied permission does not call GPS and stores nothing', () async {
    final device = _FakeDeviceLocationService(
      permission: LocationPermissionOutcome.denied,
    );
    final container = await createContainer(device: device);
    addTearDown(container.dispose);

    await container.read(shopLocationProvider.notifier).detectAndStore();

    final state = container.read(shopLocationProvider);
    expect(state.status, ShopLocationStatus.denied);
    expect(state.needsLocationRecovery, isTrue);
    expect(device.positionCount, 0);
    expect(container.read(shopLocationLocalStoreProvider).load(), isNull);
  });

  test('permanently denied surfaces permanentlyDenied status', () async {
    final device = _FakeDeviceLocationService(
      permission: LocationPermissionOutcome.permanentlyDenied,
    );
    final container = await createContainer(device: device);
    addTearDown(container.dispose);

    await container.read(shopLocationProvider.notifier).detectAndStore();

    final state = container.read(shopLocationProvider);
    expect(state.status, ShopLocationStatus.permanentlyDenied);
    expect(state.needsLocationRecovery, isTrue);
    expect(device.positionCount, 0);
  });

  test('GPS failure surfaces error status for retry or manual pick', () async {
    final device = _FakeDeviceLocationService(throwOnPosition: true);
    final container = await createContainer(device: device);
    addTearDown(container.dispose);

    await container.read(shopLocationProvider.notifier).detectAndStore();

    final state = container.read(shopLocationProvider);
    expect(state.status, ShopLocationStatus.error);
    expect(state.needsLocationRecovery, isTrue);
    expect(container.read(shopLocationLocalStoreProvider).load(), isNull);
  });

  test('setManualLocation saves pin and marks ready', () async {
    final device = _FakeDeviceLocationService(
      permission: LocationPermissionOutcome.denied,
      areaLabel: 'New Market, Bhopal',
    );
    final container = await createContainer(device: device);
    addTearDown(container.dispose);

    await container.read(shopLocationProvider.notifier).detectAndStore();
    expect(container.read(shopLocationProvider).status, ShopLocationStatus.denied);

    await container.read(shopLocationProvider.notifier).setManualLocation(
          latitude: 23.25,
          longitude: 77.40,
        );

    final state = container.read(shopLocationProvider);
    expect(state.status, ShopLocationStatus.ready);
    expect(state.location?.isManual, isTrue);
    expect(state.location?.areaLabel, 'New Market, Bhopal');
    expect(state.location?.accuracyLabel, 'Pinned manually');
    expect(device.positionCount, 0);

    final restored = container.read(shopLocationLocalStoreProvider).load();
    expect(restored?.latitude, 23.25);
    expect(restored?.longitude, 77.40);
  });

  test('ensureDetected reuses stored location without new GPS call', () async {
    final device = _FakeDeviceLocationService();
    final container = await createContainer(device: device);
    addTearDown(container.dispose);

    await container.read(shopLocationProvider.notifier).detectAndStore();
    expect(device.positionCount, 1);

    await container.read(shopLocationProvider.notifier).ensureDetected();
    expect(device.positionCount, 1);
    expect(container.read(shopLocationProvider).status, ShopLocationStatus.ready);
  });

  test('service disabled surfaces serviceDisabled status', () async {
    final device = _FakeDeviceLocationService(serviceEnabled: false);
    final container = await createContainer(device: device);
    addTearDown(container.dispose);

    await container.read(shopLocationProvider.notifier).detectAndStore();

    expect(
      container.read(shopLocationProvider).status,
      ShopLocationStatus.serviceDisabled,
    );
    expect(device.requestCount, 0);
  });
}
