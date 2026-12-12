import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/features/auth/presentation/auth_screen.dart';
import 'package:vendor_app/features/onboarding/data/device_location_service.dart';
import 'package:vendor_app/core/storage/local_preferences.dart';
import 'package:vendor_app/features/onboarding/presentation/shop_setup_screen.dart';

class _FakeDeviceLocationService implements DeviceLocationService {
  _FakeDeviceLocationService({
    this.permission = LocationPermissionOutcome.granted,
  }) : serviceEnabled = true;

  final bool serviceEnabled;
  final LocationPermissionOutcome permission;

  @override
  Future<bool> isServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermissionOutcome> requestPermission() async => permission;

  @override
  Future<DevicePosition> getCurrentPosition() async {
    return const DevicePosition(
      latitude: 23.2332,
      longitude: 77.4343,
      accuracyMeters: 12,
    );
  }

  @override
  Future<String> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    return 'MP Nagar Zone 2, Bhopal';
  }
}

class _DeniedDeviceLocationService extends _FakeDeviceLocationService {
  _DeniedDeviceLocationService()
    : super(permission: LocationPermissionOutcome.denied);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPreferences> prefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  Widget scoped(
    Widget child,
    SharedPreferences sharedPrefs, {
    DeviceLocationService? device,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
        deviceLocationServiceProvider.overrideWithValue(
          device ?? _FakeDeviceLocationService(),
        ),
      ],
      child: child,
    );
  }

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('shop setup focuses on store name and location', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);
    final sharedPrefs = await prefs();

    await tester.pumpWidget(
      scoped(const MaterialApp(home: ShopSetupScreen()), sharedPrefs),
    );
    await tester.pump();

    expect(find.text('Tell us about your shop'), findsOneWidget);
    expect(find.text('STORE NAME'), findsOneWidget);
    expect(find.text('Step 1 of 6'), findsOneWidget);
    expect(find.byKey(const Key('shop_photo_picker')), findsNothing);
    expect(find.text('Shop Photo'), findsNothing);
  });

  testWidgets('shop setup Next opens store banner step', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);
    final sharedPrefs = await prefs();

    await tester.pumpWidget(
      scoped(const MaterialApp(home: ShopSetupScreen()), sharedPrefs),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    await tester.enterText(
      find.byKey(const Key('store_name_field')),
      'Sharma General Store',
    );
    await tester.pump();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Next'));
    await tester.pumpAndSettle();

    expect(find.text('Add your store banner'), findsOneWidget);
    expect(find.text('Step 2 of 6'), findsOneWidget);
    expect(find.text('Upload banner'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
  });

  testWidgets('shop setup has no back control after authentication', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);
    final sharedPrefs = await prefs();

    await tester.pumpWidget(
      scoped(const MaterialApp(home: ShopSetupScreen()), sharedPrefs),
    );
    await tester.pump();

    expect(find.text('Tell us about your shop'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left_rounded), findsNothing);
    expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsNothing);
    expect(find.byTooltip('Back'), findsNothing);
  });

  testWidgets('shop setup detects location, shows map, and enables Next', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);
    final sharedPrefs = await prefs();

    await tester.pumpWidget(
      scoped(const MaterialApp(home: ShopSetupScreen()), sharedPrefs),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    expect(find.text('Location detected'), findsOneWidget);
    expect(
      find.text('MP Nagar Zone 2, Bhopal · Accurate to 12m'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('shop_location_map')), findsOneWidget);
    expect(find.text('Navigate'), findsOneWidget);

    var next = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Next'),
    );
    expect(next.onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('store_name_field')),
      'Sharma General Store',
    );
    await tester.pump();

    next = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Next'),
    );
    expect(next.onPressed, isNotNull);
  });

  testWidgets('shop setup Next stays disabled without a store name', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);
    final sharedPrefs = await prefs();

    await tester.pumpWidget(
      scoped(const MaterialApp(home: ShopSetupScreen()), sharedPrefs),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    expect(find.text('Location detected'), findsOneWidget);

    var next = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Next'),
    );
    expect(next.onPressed, isNull);

    await tester.enterText(find.byKey(const Key('store_name_field')), '   ');
    await tester.pump();

    next = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Next'),
    );
    expect(next.onPressed, isNull);
  });

  testWidgets(
    'denied location shows retry and select manually recovery actions',
    (WidgetTester tester) async {
      setPhoneSize(tester);
      final sharedPrefs = await prefs();

      await tester.pumpWidget(
        scoped(
          const MaterialApp(home: ShopSetupScreen()),
          sharedPrefs,
          device: _DeniedDeviceLocationService(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();

      expect(find.text('Location permission needed'), findsOneWidget);
      expect(find.byKey(const Key('location_retry')), findsOneWidget);
      expect(find.byKey(const Key('location_select_manually')), findsOneWidget);
      expect(find.text('Allow access'), findsOneWidget);
      expect(find.text('Select manually'), findsOneWidget);

      final next = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Next'),
      );
      expect(next.onPressed, isNull);

      await tester.ensureVisible(
        find.byKey(const Key('location_select_manually')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('location_select_manually')));
      await tester.pumpAndSettle();

      expect(find.text('Pin your shop'), findsOneWidget);
      expect(find.text('Use this location'), findsOneWidget);
    },
  );

  testWidgets('auth screen still renders under ProviderScope', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);
    final sharedPrefs = await prefs();

    await tester.pumpWidget(
      scoped(const MaterialApp(home: AuthScreen()), sharedPrefs),
    );

    expect(find.text('Send OTP'), findsOneWidget);
  });
}
