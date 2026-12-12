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

  testWidgets('overlaps the last three products, newest on top', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FloatingCartPill(
            itemCount: 8,
            priceLabel: '₹80',
            imageUrls: const [null, null, null, null],
            onTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final circles = [
      for (var i = 0; i < 3; i++)
        tester.getRect(find.byKey(ValueKey('cart-thumb-$i'))),
    ];
    expect(find.byKey(const ValueKey('cart-thumb-3')), findsNothing);
    expect(circles[1].left, greaterThan(circles[0].left));
    expect(circles[1].left, lessThan(circles[0].right));
    expect(circles[2].left, lessThan(circles[1].right));
  });
}
