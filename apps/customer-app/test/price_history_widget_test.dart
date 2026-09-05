import 'package:customer_app/features/products/data/product_models.dart';
import 'package:customer_app/features/products/presentation/widgets/product_detail_price_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('price history is locked without Premium', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductDetailPriceHistory(
            entries: [
              ProductPriceHistoryPoint(
                priceMinor: 10000,
                effectiveFrom: DateTime(2026, 1, 1),
              ),
            ],
            isPremium: false,
            onUpgrade: () {},
          ),
        ),
      ),
    );

    expect(find.textContaining('Premium members'), findsOneWidget);
    expect(find.text('₹100'), findsNothing);
  });

  testWidgets('price history lists entries for Premium', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductDetailPriceHistory(
            entries: [
              ProductPriceHistoryPoint(
                priceMinor: 10000,
                effectiveFrom: DateTime(2026, 1, 2),
              ),
            ],
            isPremium: true,
            onUpgrade: () {},
          ),
        ),
      ),
    );

    expect(find.text('₹100'), findsOneWidget);
    expect(find.text('2026-01-02'), findsOneWidget);
  });
}
