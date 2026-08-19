import 'package:customer_app/features/products/presentation/product_detail_screen.dart';
import 'package:customer_app/features/profile/presentation/profile_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('wishlist screen shows a two-column product grid', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: WishlistScreen())),
    );
    await tester.pump();

    expect(find.text('Your wishlist'), findsOneWidget);
    expect(find.text('iPhone 15 128GB'), findsOneWidget);
    expect(find.text('Running Shoes'), findsOneWidget);
    expect(find.text('Bluetooth Speaker'), findsOneWidget);
    expect(find.text('Samsung TV 43"'), findsOneWidget);
    expect(find.text('ADD'), findsWidgets);
    expect(find.text('Shiv Electronics'), findsWidgets);

    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 2);
  });

  testWidgets('hearting a product shows saved to wishlist toast', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: ProductDetailScreen(productId: 'wireless-earbuds'),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('product-detail-wishlist')));
    await tester.pumpAndSettle();

    expect(find.text('Saved to wishlist'), findsOneWidget);
    expect(find.text('See all items'), findsOneWidget);
  });
}
