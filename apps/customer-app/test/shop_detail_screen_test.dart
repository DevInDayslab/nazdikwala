import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/features/cart/application/cart_provider.dart';
import 'package:customer_app/features/shops/presentation/shop_detail_screen.dart';
import 'package:customer_app/features/shops/presentation/widgets/shop_detail_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/customer_test_harness.dart';

void main() {
  setUp(() {
    AppConfig.useApiOverride = false;
  });

  tearDown(() {
    AppConfig.useApiOverride = false;
  });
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

    await pumpCustomerMaterialApp(
      tester,
      home: const ShopDetailScreen(shopId: 'shiv-electronics'),
    );
    await tester.pump();

    expect(find.text('Shiv Electronics'), findsWidgets);
    expect(find.text('NW-SE-3310'), findsWidgets);
    expect(find.text('350 m  •  MP Nagar'), findsOneWidget);
    expect(find.text('Open now • 10:00 AM – 10:30 PM'), findsOneWidget);
    expect(find.text('Visit'), findsNothing);
    expect(find.text('Delivery'), findsNothing);
    expect(find.text('Place Order'), findsNothing);
    expect(find.text('About Shiv Electronics'), findsOneWidget);
    expect(find.text('Report issue'), findsOneWidget);
    expect(find.byKey(const Key('shop_logo')), findsNothing);
    expect(find.text('iPhone 15'), findsOneWidget);
    expect(find.text('Smartphone 128GB'), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
    expect(find.text('More like this'), findsOneWidget);
    expect(find.text('Exchange extra ₹2,000'), findsOneWidget);
  });

  testWidgets('shop detail keeps offer banners close to shop details', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(
      tester,
      home: const ShopDetailScreen(shopId: 'shiv-electronics'),
    );
    await tester.pump();

    // The action row (Chat, Call, …) is the bottom of the shop card.
    final statsBottom = tester.getBottomLeft(find.text('Chat').first);
    final offerTop = tester.getTopLeft(find.text('Exchange extra ₹2,000'));

    expect(offerTop.dy, greaterThan(statsBottom.dy));
    expect(offerTop.dy - statsBottom.dy, lessThan(72));
  });

  testWidgets('restaurant shop detail uses the storefront layout', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(
      tester,
      home: const ShopDetailScreen(shopId: 'punjabi-dhaba'),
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

  testWidgets('shop detail places a few products in a compact row', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(
      tester,
      home: const ShopDetailScreen(shopId: 'smart-bazaar'),
    );
    await tester.pump();

    expect(find.text('Fresh Vegetables Pack'), findsOneWidget);
    expect(find.text('Daily Essentials'), findsOneWidget);

    final first = tester.getTopLeft(find.text('Fresh Vegetables Pack'));
    final second = tester.getTopLeft(find.text('Daily Essentials'));
    expect(first.dy, closeTo(second.dy, 2));
    expect(second.dx, greaterThan(first.dx));
  });

  testWidgets('shop detail lays out storefront content across the screen', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(
      tester,
      home: const ShopDetailScreen(shopId: 'shiv-electronics'),
    );
    await tester.pump();

    final heroBottom = tester.getBottomLeft(find.byType(ShopDetailHero));
    final infoTop = tester.getTopLeft(find.text('350 m  •  MP Nagar'));

    expect(infoTop.dy, greaterThan(heroBottom.dy - 40));
    expect(infoTop.dy, lessThan(tester.view.physicalSize.height * 0.55));
  });

  testWidgets('view cart appears after adding a product from shop detail', (
    tester,
  ) async {
    await setPhoneSize(tester);

    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);
    await container.read(cartProvider.notifier).clearCart();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: ShopDetailScreen(shopId: 'shiv-electronics'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('View Cart'), findsNothing);

    tester
        .widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, 'ADD').first,
        )
        .onPressed!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));

    expect(
      container.read(cartProvider).itemCountForSeller('shiv-electronics'),
      1,
    );
    expect(find.text('View Cart'), findsOneWidget);
    expect(find.byKey(const Key('shop-catalogue-view-cart')), findsOneWidget);
  });

  testWidgets('shop detail does not show visit or delivery toggles', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(
      tester,
      home: const ShopDetailScreen(shopId: 'fresh-mart'),
    );
    await tester.pump();

    expect(find.text('Visit'), findsNothing);
    expect(find.text('Delivery'), findsNothing);
  });
}
