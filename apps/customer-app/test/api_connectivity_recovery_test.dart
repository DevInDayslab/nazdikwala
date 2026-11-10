import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/network/api_availability.dart';
import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/network/api_connectivity_recovery.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('auto-probe fires after circuit opens', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = null);

    var probeCalls = 0;
    final availability = ApiAvailability();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        apiAvailabilityProvider.overrideWith((ref) => availability),
        apiClientProvider.overrideWithValue(
          _CountingProbeClient(
            TokenStorage(prefs),
            availability: availability,
            onProbe: () => probeCalls += 1,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    container.read(apiConnectivityRecoveryProvider);
    availability.markUnreachable();

    await Future<void>.delayed(apiAutoProbeDelay);
    expect(probeCalls, 1);
    expect(availability.isUnreachable, isFalse);
  });
}

class _CountingProbeClient extends ApiClient {
  _CountingProbeClient(
    super.tokenStorage, {
    required super.availability,
    required this.onProbe,
  });

  final void Function() onProbe;

  @override
  Future<bool> probeHealth() async {
    onProbe();
    availability.markReachable();
    return true;
  }
}
