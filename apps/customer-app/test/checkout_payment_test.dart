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

  test('payment method labels stay on Nazdikwala Razorpay options', () {
    expect(CheckoutPaymentMethod.upi.label, 'UPI');
    expect(CheckoutPaymentMethod.cards.label, 'Credit / Debit Card');
    expect(CheckoutPaymentMethod.netbanking.label, 'Netbanking');
    expect(CheckoutPaymentMethod.upi.subtitle, 'Pay by any UPI app');
  });

  testWidgets('payment accordion shows methods and expands a selected option', (
    tester,
  ) async {
    await setPhoneSize(tester);
    var selected = CheckoutPaymentMethod.upi;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CheckoutPaymentCard(
            selectedMethod: selected,
            onMethodSelected: (method) => selected = method,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('UPI'), findsWidgets);
    expect(find.text('Credit / Debit Card'), findsOneWidget);
    expect(find.text('Netbanking'), findsOneWidget);
    expect(find.text('Pay with UPI apps'), findsOneWidget);
    expect(find.text('Pay with Razorpay'), findsNothing);

    await tester.tap(find.text('Credit / Debit Card'));
    await tester.pumpAndSettle();

    expect(selected, CheckoutPaymentMethod.cards);
    expect(find.text('Add a new card'), findsOneWidget);
    expect(find.text('Pay with UPI apps'), findsNothing);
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
    expect(find.text('You save'), findsOneWidget);
    expect(find.text('To pay'), findsOneWidget);
  });
}
