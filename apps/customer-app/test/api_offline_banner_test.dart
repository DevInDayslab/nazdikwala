import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/network/api_availability.dart';
import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/network/api_connectivity_recovery.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:customer_app/core/widgets/api_offline_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('shows banner when unreachable and Retry probes health', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final availability = ApiAvailability()..markUnreachable();
    final client = _ProbeClient(
      TokenStorage(prefs),
      availability: availability,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          apiAvailabilityProvider.overrideWith((ref) => availability),
          apiClientProvider.overrideWithValue(client),
        ],
        child: const MaterialApp(
          home: ApiOfflineBannerHost(child: Scaffold(body: Text('home'))),
        ),
      ),
    );

    expect(find.byKey(const Key('api_offline_banner')), findsNothing);
    await tester.pump(apiOfflineBannerDebounce);
    expect(find.byKey(const Key('api_offline_banner')), findsOneWidget);
    expect(
      find.text("Can't reach Gloxal. Check your internet connection."),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('api_offline_retry')));
    await tester.pump();

    expect(client.probeCalls, 1);
    expect(availability.isUnreachable, isFalse);
    await tester.pump();
    expect(find.byKey(const Key('api_offline_banner')), findsNothing);
  });

  testWidgets('toggling reachability keeps an open dialog mounted', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final availability = ApiAvailability();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          apiAvailabilityProvider.overrideWith((ref) => availability),
        ],
        child: MaterialApp(
          builder: (context, child) {
            return ApiOfflineBannerHost(
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: TextButton(
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (_) => const AlertDialog(
                        title: Text('dlg'),
                        content: TextField(),
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('dlg'), findsOneWidget);

    availability.markUnreachable();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('dlg'), findsOneWidget);
    expect(find.byKey(const Key('api_offline_banner')), findsNothing);
    await tester.pump(apiOfflineBannerDebounce);
    expect(find.byKey(const Key('api_offline_banner')), findsOneWidget);

    availability.markReachable();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('dlg'), findsOneWidget);
    expect(find.byKey(const Key('api_offline_banner')), findsNothing);
  });

  testWidgets('debounce hides sub-second unreachable flashes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final availability = ApiAvailability();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          apiAvailabilityProvider.overrideWith((ref) => availability),
        ],
        child: const MaterialApp(
          home: ApiOfflineBannerHost(child: Scaffold(body: Text('home'))),
        ),
      ),
    );

    availability.markUnreachable();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('api_offline_banner')), findsNothing);

    availability.markReachable();
    await tester.pump(apiOfflineBannerDebounce);
    expect(find.byKey(const Key('api_offline_banner')), findsNothing);
  });

  testWidgets('auto-probes health when circuit opens', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = null);

    final availability = ApiAvailability();
    final client = _ProbeClient(
      TokenStorage(prefs),
      availability: availability,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          apiAvailabilityProvider.overrideWith((ref) => availability),
          apiClientProvider.overrideWithValue(client),
        ],
        child: const MaterialApp(
          home: ApiOfflineBannerHost(child: Scaffold(body: Text('home'))),
        ),
      ),
    );

    availability.markUnreachable();
    await tester.pump();
    expect(client.probeCalls, 0);

    await tester.pump(apiAutoProbeDelay);
    expect(client.probeCalls, 1);
    expect(availability.isUnreachable, isFalse);
  });
}

class _ProbeClient extends ApiClient {
  _ProbeClient(super.tokenStorage, {super.availability});

  var probeCalls = 0;

  @override
  Future<bool> probeHealth() async {
    probeCalls += 1;
    availability.markReachable();
    return true;
  }
}
