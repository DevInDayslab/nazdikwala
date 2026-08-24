import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'package:vendor_app/features/orders/presentation/new_order_request_screen.dart';
import 'package:vendor_app/features/orders/presentation/payment_claimed_screen.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('renders payment claimed preview content', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: PaymentClaimedScreen()),
    );

    expect(find.text('PAYMENT CLAIMED'), findsOneWidget);
    expect(find.text('Rahul marked as paid'), findsOneWidget);
    expect(find.text('₹450'), findsOneWidget);
    expect(find.text('Order #1032 · via GPay'), findsOneWidget);
    expect(find.text('ORDER SUMMARY'), findsOneWidget);
    expect(find.text('2x Paneer Butter Masala'), findsOneWidget);
    expect(find.text('₹320'), findsOneWidget);
    expect(find.text('4x Tandoori Roti'), findsOneWidget);
    expect(find.text('₹80'), findsOneWidget);
    expect(find.text('Taxes & charges'), findsOneWidget);
    expect(find.text('₹50'), findsOneWidget);
    expect(
      find.text('Shop No. 12, MP Nagar Zone 2, near Bus Stand, Bhopal'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Check your PhonePe / GPay / Paytm app'),
      findsOneWidget,
    );
    expect(find.text('Payment Received – Proceed'), findsOneWidget);
    expect(find.text('Payment Not Received'), findsOneWidget);
  });

  testWidgets('payment action callbacks fire', (tester) async {
    setPhoneSize(tester);

    var received = false;
    var notReceived = false;

    await tester.pumpWidget(
      MaterialApp(
        home: PaymentClaimedScreen(
          onPaymentReceived: () => received = true,
          onPaymentNotReceived: () => notReceived = true,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('payment_received_button')));
    await tester.pump();
    expect(received, isTrue);

    await tester.tap(find.byKey(const Key('payment_not_received_button')));
    await tester.pump();
    expect(notReceived, isTrue);
  });

  testWidgets('accept order navigates to payment claimed screen', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: NewOrderRequestScreen()),
    );

    await tester.tap(find.byKey(const Key('accept_order_button')));
    await tester.pumpAndSettle();

    expect(find.text('PAYMENT CLAIMED'), findsOneWidget);
    expect(find.text('Rahul marked as paid'), findsOneWidget);
    expect(find.text('Payment Received – Proceed'), findsOneWidget);
  });

  testWidgets('payment received navigates to dashboard', (tester) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: const PaymentClaimedScreen(),
    );

    await tester.tap(find.byKey(const Key('payment_received_button')));
    await tester.pumpAndSettle();

    expect(find.byType(PaymentClaimedScreen), findsNothing);
    expect(find.text('Online'), findsOneWidget);
    expect(find.byType(VendorBottomNav), findsOneWidget);
  });
}
