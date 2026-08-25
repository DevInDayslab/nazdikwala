import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/home/presentation/vendor_dashboard_screen.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/onboarding/presentation/fulfillment_payment_screen.dart';
import 'package:vendor_app/features/onboarding/presentation/launch_confirmation_screen.dart';
import 'package:vendor_app/features/onboarding/domain/vendor_business_category.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('shows live confirmation with shop name and radius',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: const LaunchConfirmationScreen(
        shopName: 'Sharma General Store',
      ),
    );

    expect(find.text("You're live on nazdikwala!"), findsOneWidget);
    expect(
      find.text(
        'Sharma General Store is now visible to customers within 50 meters.',
      ),
      findsOneWidget,
    );
    expect(find.text('Go to Dashboard'), findsOneWidget);
  });

  testWidgets('go to dashboard replaces stack with dashboard',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: const LaunchConfirmationScreen(
        shopName: 'Sharma General Store',
      ),
    );

    await tester.tap(find.byKey(const Key('go_to_dashboard')));
    await tester.pumpAndSettle();

    expect(find.byType(VendorShellScreen), findsOneWidget);
    expect(find.byType(VendorDashboardScreen), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Sharma General Store'), findsWidgets);
    expect(find.text("You're live on nazdikwala!"), findsNothing);
  });

  testWidgets('fulfillment launch opens confirmation screen',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: const FulfillmentPaymentScreen(
        vertical: BusinessCategory.retail,
        categoryId: 'grocery-kirana',
        shopName: 'Sharma General Store',
      ),
    );

    await tester.tap(find.byKey(const Key('launch_store_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('store_timings_launch')));
    await tester.pumpAndSettle();

    expect(find.byType(LaunchConfirmationScreen), findsOneWidget);
    expect(find.text("You're live on nazdikwala!"), findsOneWidget);
    expect(
      find.text(
        'Sharma General Store is now visible to customers within 50 meters.',
      ),
      findsOneWidget,
    );
  });
}
