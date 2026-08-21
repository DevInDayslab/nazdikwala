import 'package:customer_app/core/routing/app_router.dart';
import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/categories/presentation/categories_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('categories screen lists nearby browse sections', (tester) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(const MaterialApp(home: CategoriesScreen()));
    await tester.pump();

    expect(find.text('Search shops, food, jobs...'), findsOneWidget);
    expect(find.text('Shop'), findsOneWidget);
    expect(find.text('Services'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Shop nearby'), findsOneWidget);
    expect(find.text('Grocery'), findsOneWidget);
    expect(find.text('Electronics'), findsWidgets);
    expect(find.text('Tailoring'), findsOneWidget);
    expect(find.text('Home services'), findsOneWidget);
    expect(find.text('Plumbers'), findsOneWidget);
    expect(find.text('Electricians'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Stores in spotlight'),
      find.byKey(const Key('categories-scroll')),
      const Offset(0, -350),
    );
    expect(find.text('Stores in spotlight'), findsOneWidget);
  });

  testWidgets('categories tab via shell does not throw', (tester) async {
    await setPhoneSize(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final router = createAppRouter();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    router.go(AppRoutes.categories);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Shop nearby'), findsOneWidget);
    expect(find.text('Grocery'), findsOneWidget);
    expect(find.text('Tailoring'), findsOneWidget);
  });
}
