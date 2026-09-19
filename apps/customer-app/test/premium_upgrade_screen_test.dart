import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/profile/application/profile_provider.dart';
import 'package:customer_app/features/profile/presentation/premium_upgrade_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_profile_repository.dart';

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpPremium(WidgetTester tester) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = false;
    addTearDown(() => AppConfig.useApiOverride = null);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const PremiumUpgradeScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('shows buy screen with benefits and payment methods', (
    tester,
  ) async {
    await pumpPremium(tester);

    expect(find.text('Go Premium'), findsWidgets);
    expect(find.text('More nearby. More possibilities.'), findsOneWidget);
    expect(find.text('Explore further'), findsOneWidget);
    expect(find.text('Every shop nearby'), findsOneWidget);
    expect(find.text('Track price history'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Pay with Razorpay'),
      find.byType(ListView),
      const Offset(0, -300),
    );
    expect(find.text('Pay with Razorpay'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Pay with Wallet'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    expect(find.text('Pay with Wallet'), findsOneWidget);
    expect(find.text('Total today'), findsOneWidget);
    expect(find.text('Pay ₹99 with Razorpay'), findsOneWidget);
  });

  testWidgets('shows member screen after a demo purchase', (tester) async {
    await pumpPremium(tester);

    await tester.tap(find.text('Pay ₹99 with Razorpay'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Your Premium'), findsOneWidget);
    expect(find.text("You're a Premium member"), findsOneWidget);
    expect(find.text('Payment successful · ₹99 paid'), findsOneWidget);
    expect(find.text('Plan details'), findsOneWidget);
    expect(find.text('Your unlocked benefits'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Cancel subscription'),
      find.byType(ListView),
      const Offset(0, -400),
    );
    expect(find.text('Cancel subscription'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Need help? Contact support'),
      find.byType(ListView),
      const Offset(0, -300),
    );
    expect(find.text('Explore Premium benefits'), findsOneWidget);
    expect(find.text('Need help? Contact support'), findsOneWidget);
  });
}
