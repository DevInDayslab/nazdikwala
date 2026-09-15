import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/routing/app_router.dart';
import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/orders/presentation/order_detail_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/session_prefs.dart';

void main() {
  setUp(() {
    AppConfig.useApiOverride = false;
  });

  tearDown(() {
    AppConfig.useApiOverride = null;
  });

  test('clears cart only after Razorpay capture or non-Razorpay place', () {
    expect(
      shouldClearSellerCartAfterPlace(
        isRazorpay: true,
        razorpayCaptured: false,
      ),
      isFalse,
    );
    expect(
      shouldClearSellerCartAfterPlace(
        isRazorpay: true,
        razorpayCaptured: true,
      ),
      isTrue,
    );
    expect(
      shouldClearSellerCartAfterPlace(
        isRazorpay: false,
        razorpayCaptured: false,
      ),
      isTrue,
    );
  });

  testWidgets(
    'placed order replaces checkout with order details',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final prefs = await prefsWithCompletedSession();
      final router = createAppRouter(prefs: prefs);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();

      router.go(AppRoutes.checkoutPath('ravi-electronics'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(router.state.uri.path, AppRoutes.checkoutPath('ravi-electronics'));

      openPlacedOrder('past-dhaba');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(router.state.uri.path, AppRoutes.orderDetailPath('past-dhaba'));
      expect(find.text('No items found for this seller.'), findsNothing);
      expect(find.text('Punjabi Dhaba'), findsWidgets);
    },
  );
}
