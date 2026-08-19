import 'package:customer_app/features/shops/presentation/shop_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('shop detail shows storefront content for a known shop', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: ShopDetailScreen(shopId: 'shiv-electronics')),
    );
    await tester.pump();

    expect(find.text('Shiv Electronics'), findsWidgets);
    expect(find.text('NW-SE-3310'), findsWidgets);
    expect(find.text('350 m  •  MP Nagar'), findsOneWidget);
    expect(find.text('Open now • 10:00 AM – 10:30 PM'), findsOneWidget);
    expect(find.text('Visit'), findsOneWidget);
    expect(find.text('Delivery'), findsOneWidget);
    expect(find.text('Place Order'), findsNothing);
    expect(find.text('About Shiv Electronics'), findsOneWidget);
    expect(find.text('Report issue'), findsOneWidget);
    expect(find.text('iPhone 15'), findsOneWidget);
    expect(find.text('Smartphone 128GB'), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
    expect(find.text('More like this'), findsOneWidget);
  });

  testWidgets('restaurant shop detail uses the storefront layout', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: ShopDetailScreen(shopId: 'punjabi-dhaba')),
    );
    await tester.pump();

    expect(find.text('Punjabi Dhaba'), findsWidgets);
    expect(find.text('NW-PD-4412'), findsWidgets);
    expect(find.text('Menu'), findsOneWidget);
    expect(find.text('Popular dishes'), findsOneWidget);
    expect(find.text('About Punjabi Dhaba'), findsOneWidget);
    expect(find.text('Butter Chicken'), findsOneWidget);
    expect(find.text('Dal Makhani'), findsOneWidget);
  });

  testWidgets('shop detail hides delivery when the shop is visit-only', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: ShopDetailScreen(shopId: 'maa-tailors')),
    );
    await tester.pump();

    expect(find.text('Maa Tailors'), findsWidgets);
    expect(find.text('Visit'), findsNothing);
    expect(find.text('Delivery'), findsNothing);
    expect(find.text('Place Order'), findsNothing);
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
  });
}
