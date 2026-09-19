import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/discovery/application/discovery_radius.dart';
import 'package:customer_app/features/discovery/presentation/premium_radius_chips.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('premium radius defaults to 25 km and ignores unknown values', () {
    expect(sanitizePremiumRadiusMeters(null), kPremiumDefaultRadiusMeters);
    expect(sanitizePremiumRadiusMeters(7000), kPremiumDefaultRadiusMeters);
    expect(sanitizePremiumRadiusMeters(10000), 10000);
    expect(sanitizePremiumRadiusMeters(50000), 50000);
  });

  test('chips only change the request radius for Premium', () {
    expect(
      clientDiscoveryRadius(
        isPremium: false,
        premiumRadiusMeters: 50000,
      ),
      kFreeDiscoveryRadiusMeters,
    );
    expect(
      clientDiscoveryRadius(
        isPremium: true,
        premiumRadiusMeters: 15000,
      ),
      15000,
    );
  });

  test('persisted premium radius defaults to 25 km', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    expect(container.read(premiumRadiusMetersProvider), 25000);

    await container
        .read(premiumRadiusMetersProvider.notifier)
        .setRadiusMeters(10000);
    expect(container.read(premiumRadiusMetersProvider), 10000);
    expect(prefs.getInt(premiumRadiusPrefsKey), 10000);
  });

  testWidgets('premium radius chips emit the selected meters', (tester) async {
    var selected = 25000;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: PremiumRadiusChips(
            selectedMeters: selected,
            onSelected: (meters) => selected = meters,
          ),
        ),
      ),
    );

    await tester.tap(find.text('10 km'));
    expect(selected, 10000);
    expect(find.text('5 km'), findsOneWidget);
    expect(find.text('50 km'), findsOneWidget);
  });
}
