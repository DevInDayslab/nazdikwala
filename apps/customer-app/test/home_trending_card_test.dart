import 'package:customer_app/features/home/data/home_feed_models.dart';
import 'package:customer_app/features/home/presentation/widgets/home_trending_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const item = HomeProductItem(
  id: 'p1',
  name: 'A product with a rather long name that wraps',
  originalPrice: '₹12',
  salePrice: '₹10',
  discountPercent: 17,
  imageColor: Colors.brown,
  placeholderIcon: Icons.inventory_2_outlined,
  rating: 4.6,
);

void main() {
  Future<void> pump(WidgetTester tester, int quantity, double scale) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => SizedBox(
                height: HomeTrendingCard.height(context),
                child: HomeTrendingCard(item: item, cartQuantity: quantity),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('framed square picture, ADD on its edge, price above name', (
    tester,
  ) async {
    await pump(tester, 0, 1);
    final image = tester.getRect(find.byKey(const Key('product-tile-frame')));
    expect(image.width, 108);
    expect(image.height, 108);
    final add = tester.getRect(find.byKey(const Key('product-tile-add')));
    expect(add.top, lessThan(image.bottom));
    expect(add.bottom, greaterThan(image.bottom));
    expect(
      tester.getTopLeft(find.text('₹10')).dy,
      lessThan(tester.getTopLeft(find.textContaining('rather long')).dy),
    );
    expect(find.text('17% OFF'), findsOneWidget);
    // No photo: an illustration, not a bare icon.
    expect(find.byKey(const Key('product-tile-no-photo')), findsOneWidget);
  });

  testWidgets('large text fits and the stepper takes ADD\'s place', (
    tester,
  ) async {
    await pump(tester, 3, 1.3);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('product-tile-add')), findsNothing);
    expect(find.byKey(const Key('product-tile-stepper')), findsOneWidget);
    final image = tester.getRect(find.byKey(const Key('product-tile-frame')));
    expect(tester.getRect(find.text('3')).center.dy, closeTo(image.bottom, 2));
  });
}
