import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_colors.dart';
import 'package:customer_app/features/home/data/home_feed_models.dart';
import 'package:customer_app/features/home/presentation/home_screen.dart';
import 'package:customer_app/features/home/presentation/widgets/home_sponsored_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/session_prefs.dart';

void main() {
  setUp(() => AppConfig.useApiOverride = false);
  tearDown(() => AppConfig.useApiOverride = null);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> drain(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  testWidgets('the banner reaches the top and the search stays pinned', (
    tester,
  ) async {
    phone(tester);
    final prefs = await prefsWithCompletedSession();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: Scaffold(body: HomeScreen())),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final location = find.byKey(const Key('home-location-button'));
    expect(location.hitTestable(), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    final banner = find.byType(HomeSponsoredBanner);
    expect(tester.getRect(banner).top, 0);
    expect(tester.getRect(banner).left, 0);
    expect(tester.getRect(banner).width, 390);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    expect(tester.getRect(find.byType(TextField)).top, lessThan(80));
    expect(location.hitTestable(), findsNothing);
    await drain(tester);
  });

  testWidgets('a banner whose picture fails keeps the navy and the scrim', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: HomeSponsoredBanner(
              headerInset: 200,
              contentHeight: 150,
              banners: [
                HomeSponsoredBannerData(
                  imageUrl: 'https://example.invalid/x.png',
                  badgeLabel: 'Sponsored',
                  headline: 'Sale',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(tester.getSize(find.byType(HomeSponsoredBanner)).height, 350);
    expect(find.byKey(const Key('hero-scrim')), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == AppColors.navy,
      ),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
    await drain(tester);
  });

  testWidgets('a loading banner still fills the width', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            // Loose constraints, as inside the hero's stack.
            body: Stack(
              children: [
                HomeSponsoredBanner(
                  headerInset: 200,
                  contentHeight: 150,
                  banners: [],
                  isLoading: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(HomeSponsoredBanner)).width, 390);
    await drain(tester);
  });
}
