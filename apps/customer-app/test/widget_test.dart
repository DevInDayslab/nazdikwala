import 'package:customer_app/core/constants/app_constants.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/onboarding/presentation/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('renders splash screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.binding.setSurfaceSize(const Size(390, 844));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: SplashScreen()),
      ),
    );

    expect(
      find.text(AppConstants.tagline),
      findsOneWidget,
    );

    addTearDown(() => tester.binding.setSurfaceSize(null));
  });
}
