import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/features/onboarding/data/shop_location_local_store.dart';
import 'package:vendor_app/main.dart';

void main() {
  testWidgets('renders store tab on launch', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const VendorApp(),
      ),
    );

    expect(find.text('Store'), findsWidgets);
    expect(find.text('Operating Hours & Timings'), findsOneWidget);
    expect(find.text('Sharma General Store'), findsOneWidget);
  });
}
