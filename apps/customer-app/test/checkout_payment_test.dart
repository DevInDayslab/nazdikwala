import 'package:customer_app/features/cart/data/checkout_constants.dart';
import 'package:customer_app/features/cart/presentation/widgets/checkout_payment_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  test('checkout supports direct UPI, Razorpay, and COD', () {
    expect(
      CheckoutPaymentMethod.values,
      [
        CheckoutPaymentMethod.upi,
        CheckoutPaymentMethod.razorpay,
        CheckoutPaymentMethod.cod,
      ],
    );
    expect(CheckoutPaymentMethod.upi.apiValue, 'DIRECT_UPI');
    expect(CheckoutPaymentMethod.razorpay.apiValue, 'RAZORPAY');
    expect(CheckoutPaymentMethod.cod.apiValue, 'COD');
  });

  testWidgets('payment card shows Razorpay alongside UPI and COD', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CheckoutPaymentCard(
            selectedMethod: CheckoutPaymentMethod.upi,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Direct UPI'), findsOneWidget);
    expect(find.text('Cash on delivery'), findsOneWidget);
    expect(find.text('Pay with Razorpay'), findsOneWidget);
    expect(find.text('Credit / Debit Card'), findsNothing);
    expect(find.text('Netbanking'), findsNothing);
    expect(
      find.textContaining('Nazdikwala does not hold this money'),
      findsOneWidget,
    );
  });

  testWidgets('total amount card expands to show the payable breakdown', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CheckoutTotalCard(
            itemTotal: 1400,
            deliveryFee: 49,
            totalPayable: 1449,
            savings: 120,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Total Amount'), findsOneWidget);
    expect(find.text('₹1,449'), findsOneWidget);
    expect(find.text('Item total'), findsNothing);

    await tester.tap(find.text('Total Amount'));
    await tester.pumpAndSettle();

    expect(find.text('Item total'), findsOneWidget);
    expect(find.text('Delivery fee'), findsOneWidget);
    expect(find.text('Tax'), findsOneWidget);
    expect(find.text('Platform fee'), findsOneWidget);
    expect(find.text('You save'), findsOneWidget);
    expect(find.text('To pay'), findsOneWidget);
  });

  testWidgets('checkout bottom bar places the order instead of paying now', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CheckoutBottomBar(
            totalPayable: 249,
            selectedMethod: CheckoutPaymentMethod.upi,
            onProceed: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Place order'), findsOneWidget);
    expect(find.text('Pay ₹249'), findsNothing);
  });
}
