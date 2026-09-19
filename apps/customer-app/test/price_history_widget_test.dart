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
            nearbySellers: const [
              NearbySkuSeller(
                productId: 'p-2',
                vendorId: 'v-2',
                vendorName: 'Kirana Mart',
                priceMinor: 9500,
                distanceMeters: 1200,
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
    expect(find.text('Kirana Mart'), findsNothing);
  });

  testWidgets('price history lists timeline and nearby sellers for Premium', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductDetailPriceHistory(
            entries: [
              ProductPriceHistoryPoint(
                priceMinor: 12000,
                mrpMinor: 15000,
                effectiveFrom: DateTime(2026, 1, 2),
              ),
              ProductPriceHistoryPoint(
                priceMinor: 10000,
                mrpMinor: 15000,
                effectiveFrom: DateTime(2026, 3, 1),
              ),
            ],
            nearbySellers: const [
              NearbySkuSeller(
                productId: 'p-2',
                vendorId: 'v-2',
                vendorName: 'Kirana Mart',
                priceMinor: 9500,
                distanceMeters: 1200,
              ),
            ],
            isPremium: true,
            onUpgrade: () {},
          ),
        ),
      ),
    );

    expect(find.text('High ₹120  ·  Low ₹100'), findsOneWidget);
    expect(find.text('Now ₹100  ·  was ₹120'), findsOneWidget);
    expect(find.text('2026-01-02'), findsOneWidget);
    expect(find.text('2026-03-01'), findsOneWidget);
    expect(find.text('₹120'), findsWidgets);
    expect(find.text('₹100'), findsWidgets);
    expect(find.text('MRP ₹150'), findsWidgets);
    expect(find.text('Nearby sellers'), findsOneWidget);
    expect(find.text('Kirana Mart'), findsOneWidget);
    expect(find.text('1.2 km'), findsOneWidget);
    expect(find.text('₹95'), findsOneWidget);
  });
}
