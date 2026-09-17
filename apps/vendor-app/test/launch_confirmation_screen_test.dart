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

  testWidgets('shows pending review copy for a submitted shop',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: const LaunchConfirmationScreen(
        shopName: 'Sharma General Store',
      ),
    );

    expect(find.text('Submitted for review'), findsOneWidget);
    expect(
      find.text(
        "Sharma General Store is waiting for admin approval. "
        "It won't be visible to customers until then.",
      ),
      findsOneWidget,
    );
    expect(find.text('Check status'), findsOneWidget);
  });

  testWidgets('shows rejected copy when verification failed',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: const LaunchConfirmationScreen(
        shopName: 'Sharma General Store',
        verificationStatus: 'REJECTED',
      ),
    );

    expect(find.text('Application not approved'), findsOneWidget);
    expect(find.text('Check status'), findsOneWidget);
  });

  testWidgets('check status with verified profile opens dashboard',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: const LaunchConfirmationScreen(
        shopName: 'Sharma General Store',
      ),
    );

    await tester.tap(find.byKey(const Key('check_status')));
    await tester.pumpAndSettle();

    expect(find.byType(VendorShellScreen), findsOneWidget);
    expect(find.byType(VendorDashboardScreen), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Sharma General Store'), findsWidgets);
    expect(find.text('Submitted for review'), findsNothing);
  });

  testWidgets('fulfillment launch opens pending review screen',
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

    await tester.enterText(
      find.byKey(const Key('fulfillment_fee_field')),
      '20',
    );
    await tester.enterText(
      find.byKey(const Key('upi_id_field')),
      'sharmastore@upi',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('launch_store_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('store_timings_launch')));
    await tester.pumpAndSettle();

    expect(find.byType(LaunchConfirmationScreen), findsOneWidget);
    expect(find.text('Submitted for review'), findsOneWidget);
    expect(
      find.text(
        "Sharma General Store is waiting for admin approval. "
        "It won't be visible to customers until then.",
      ),
      findsOneWidget,
    );
  });
}
