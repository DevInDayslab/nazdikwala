import 'package:customer_app/features/cart/presentation/widgets/checkout_razorpay_pay_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/customer_test_harness.dart';

void main() {
  testWidgets('Pay now is enabled until tapped', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCustomerMaterialApp(
      tester,
      home: const Scaffold(
        body: CheckoutRazorpayPaySection(
          orderId: 'order-1',
          showSectionTitle: false,
        ),
      ),
    );
    await tester.pump();

    final button = tester.widget<FilledButton>(
      find.byKey(const Key('order-pay-now-button')),
    );
    expect(button.onPressed, isNotNull);
    expect(find.text('Pay now'), findsOneWidget);
  });
}
