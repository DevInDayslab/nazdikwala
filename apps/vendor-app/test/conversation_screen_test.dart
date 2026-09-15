import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'package:vendor_app/features/messages/domain/message_thread.dart';
import 'package:vendor_app/features/messages/presentation/conversation_screen.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  final rahul = MessageThreadPreviewData.threads.firstWhere(
    (thread) => thread.id == 'rahul',
  );

  testWidgets('conversation shows header, order card, bubbles and composer', (
    tester,
  ) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: ConversationScreen(thread: rahul),
    );

    expect(find.text('Rahul Sharma'), findsOneWidget);
    expect(find.text('Order #1032 · 1.2 km away'), findsOneWidget);
    expect(find.byKey(const Key('conversation_call')), findsOneWidget);
    expect(find.text('Order #1032 · 2 items'), findsOneWidget);
    expect(find.text('₹450 · Preparing'), findsOneWidget);
    expect(find.text('View'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Can you deliver by 7pm?'), findsOneWidget);
    expect(
      find.text('Yes, packing it now. My rider will reach by 6:50.'),
      findsOneWidget,
    );
    expect(find.text('6:14 PM · Read'), findsOneWidget);
    expect(
      find.textContaining('Customer claimed payment'),
      findsOneWidget,
    );
    expect(find.text('On the way'), findsOneWidget);
    expect(find.text('Out of stock'), findsOneWidget);
    expect(find.text('Thanks!'), findsOneWidget);
    expect(find.text('Message Rahul'), findsOneWidget);
  });

  testWidgets('quick reply appends a vendor bubble', (tester) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: ConversationScreen(thread: rahul),
    );

    await tester.tap(find.byKey(const Key('conversation_quick_reply_0')));
    await tester.pumpAndSettle();

    expect(find.text('On the way'), findsWidgets);
  });

  testWidgets('composer send adds a vendor message', (tester) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: ConversationScreen(thread: rahul),
    );

    await tester.enterText(
      find.byKey(const Key('conversation_composer')),
      'Leaving in 5 mins',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('conversation_send')));
    await tester.pumpAndSettle();

    expect(find.text('Leaving in 5 mins'), findsOneWidget);
  });

  testWidgets('messages tab opens conversation for customer thread', (
    tester,
  ) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(initialTab: VendorNavItem.messages),
    );

    await tester.tap(find.text('Rahul Sharma'));
    await tester.pumpAndSettle();

    expect(find.text('Can you deliver by 7pm?'), findsOneWidget);
    expect(find.byKey(const Key('conversation_composer')), findsOneWidget);
  });

  testWidgets('plus opens photo attachment options', (tester) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: ConversationScreen(thread: rahul),
    );

    await tester.tap(find.byKey(const Key('conversation_attach')));
    await tester.pumpAndSettle();

    expect(find.text('Photo library'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
  });

  testWidgets('picked photo is staged and sent from the composer', (
    tester,
  ) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: ConversationScreen(
        thread: rahul,
        onPickMedia: (_) async => 'assets/images/catalog/parle_g.jpg',
      ),
    );

    await tester.tap(find.byKey(const Key('conversation_attach')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('conversation_attach_gallery')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('conversation_send')));
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsWidgets);
  });
}
