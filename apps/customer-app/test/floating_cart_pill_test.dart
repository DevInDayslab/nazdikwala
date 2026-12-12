import 'package:customer_app/features/cart/presentation/floating_cart_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('pill appears with items, shows the count and opens the cart', (
    tester,
  ) async {
    var opened = 0;
    Widget pill(int count) => MaterialApp(
      home: Scaffold(
        body: FloatingCartPill(
          itemCount: count,
          priceLabel: '₹10',
          onTap: () => opened++,
        ),
      ),
    );

    await tester.pumpWidget(pill(0));
    expect(find.text('View cart'), findsNothing);

    await tester.pumpWidget(pill(2));
    await tester.pumpAndSettle();
    expect(find.text('2 items • ₹10'), findsOneWidget);
    await tester.tap(find.byKey(const Key('view-cart-bar')));
    expect(opened, 1);

    await tester.pumpWidget(pill(0));
    await tester.pumpAndSettle();
    expect(find.text('View cart'), findsNothing);
  });
}
