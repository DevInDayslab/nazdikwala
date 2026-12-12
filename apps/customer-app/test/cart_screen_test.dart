import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/cart/presentation/cart_screen.dart';
import 'package:customer_app/features/cart/presentation/widgets/cart_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    AppConfig.useApiOverride = false;
  });

  tearDown(() {
    AppConfig.useApiOverride = null;
  });

  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('empty cart shows shopping and categories actions', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CartEmptyState())),
    );
    await tester.pump();

    expect(find.text('Empty Cart'), findsOneWidget);
    expect(
      find.text(
        "Looks like you haven't added anything yet.\nStart exploring nearby shops!",
      ),
      findsOneWidget,
    );
    expect(find.text('Start Shopping'), findsOneWidget);
    expect(find.text('Browse Categories'), findsOneWidget);
  });

  testWidgets('cart screen uses orders-style header, tabs, and shop cards', (
    tester,
  ) async {
    await setPhoneSize(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: CartScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('My Cart'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Delivery'), findsOneWidget);
    expect(find.text('Pickup'), findsOneWidget);
    expect(find.textContaining('in your cart'), findsOneWidget);
    expect(find.text('Shiv Electronics'), findsOneWidget);
    expect(find.text('View shop'), findsNothing);
    expect(find.text('Checkout'), findsWidgets);
  });
}
