import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/features/onboarding/data/device_location_service.dart';
import 'package:vendor_app/features/onboarding/data/shop_location_local_store.dart';
import 'package:vendor_app/features/onboarding/presentation/store_banner_screen.dart';

class _FakeDeviceLocationService implements DeviceLocationService {
  @override
  Future<bool> isServiceEnabled() async => true;

  @override
  Future<LocationPermissionOutcome> requestPermission() async =>
      LocationPermissionOutcome.granted;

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<Widget> wrap(Widget child) async {
    SharedPreferences.setMockInitialValues({
      'vendor_shop_location':
          '{"latitude":23.2332,"longitude":77.4343,"accuracyMeters":12,'
          '"areaLabel":"MP Nagar Zone 2, Bhopal"}',
    });
    final prefs = await SharedPreferences.getInstance();
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        deviceLocationServiceProvider.overrideWithValue(
          _FakeDeviceLocationService(),
        ),
      ],
      child: MaterialApp(home: child),
    );
  }

  testWidgets('store banner shows upload slot, preview, skip and next', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const StoreBannerScreen(shopName: 'Sharma General Store'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    expect(find.text('Add your store banner'), findsOneWidget);
    expect(find.text('Step 2 of 6'), findsOneWidget);
    expect(find.byKey(const Key('store_banner_upload')), findsOneWidget);
    expect(find.text('Upload banner'), findsOneWidget);
    expect(find.text('HOW CUSTOMERS WILL SEE IT'), findsOneWidget);
    expect(find.text('SHOP PROFILE PHOTO'), findsOneWidget);
    expect(find.byKey(const Key('shop_photo_picker')), findsOneWidget);
    expect(find.text('Add profile photo'), findsOneWidget);
    expect(find.text('Banner preview'), findsOneWidget);
    expect(find.text('Sharma General Store'), findsOneWidget);
    expect(find.text('SG'), findsNWidgets(2));
    expect(find.textContaining('MP Nagar Zone 2'), findsOneWidget);
    expect(find.byKey(const Key('store_banner_skip')), findsOneWidget);
    expect(find.byKey(const Key('store_banner_next')), findsOneWidget);
  });

  testWidgets('skip continues to business category step', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const StoreBannerScreen(shopName: 'Sharma General Store'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('store_banner_skip')));
    await tester.pumpAndSettle();

    expect(find.text('What do you sell?'), findsOneWidget);
    expect(find.text('Step 3 of 6'), findsOneWidget);
  });
}
