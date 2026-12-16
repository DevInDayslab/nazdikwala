import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/home/presentation/home_screen.dart';
import 'package:customer_app/features/home/presentation/widgets/home_category_row.dart';
import 'package:customer_app/features/home/presentation/widgets/home_discovery_tabs.dart';
import 'package:customer_app/features/profile/presentation/profile_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/session_prefs.dart';

void main() {
  setUp(() => AppConfig.useApiOverride = false);
  tearDown(() => AppConfig.useApiOverride = null);

  testWidgets('home tabs swap the page content without leaving home', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prefs = await prefsWithCompletedSession();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: Scaffold(body: HomeScreen())),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    Future<void> select(int index) async {
      // Drag the tab row only, so the page itself does not scroll.
      final tabs = find.ancestor(
        of: find.byKey(const Key('folder-tab-0')),
        matching: find.byType(SingleChildScrollView),
      );
      final x = tester.getCenter(find.byKey(Key('folder-tab-$index'))).dx;
      await tester.drag(tabs, Offset(195 - x, 0));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(Key('folder-tab-$index')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    // Buy / Sell sits between Top Rated and Favourites.
    await select(3);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(SavedList), findsOneWidget);
    expect(find.byType(HomeCategoryRow), findsNothing);

    await select(1);
    expect(find.byType(TopRatedTab), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(SavedList), findsNothing);

    await select(0);
    expect(find.byType(HomeCategoryRow), findsOneWidget);
    expect(find.byType(TopRatedTab), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });
}
