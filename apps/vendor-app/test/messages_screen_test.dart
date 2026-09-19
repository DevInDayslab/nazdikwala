import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/core/widgets/customer_avatar.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'package:vendor_app/features/messages/domain/message_thread.dart';
import 'package:vendor_app/features/messages/presentation/messages_screen.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('renders search, system alert, filters, and customer threads',
      (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MessagesScreen()),
      ),
    );

    expect(find.text('Customer Chats & Alerts'), findsOneWidget);
    expect(find.text('Search chats or customers...'), findsOneWidget);
    expect(find.text('Nazdikwala System'), findsOneWidget);
    expect(find.text('Your ad campaign ended'), findsOneWidget);
    expect(find.text('View Details >'), findsOneWidget);
    expect(find.text('2h ago'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Unread'), findsOneWidget);
    expect(find.text('Alerts'), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Rahul Sharma'), findsOneWidget);
    expect(find.text('Can you deliver by 7pm?'), findsOneWidget);
    expect(find.text('Order #1025'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Rahul Sharma')).dy,
      lessThan(tester.getTopLeft(find.text('Order #1025')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Order #1025')).dy,
      lessThan(tester.getTopLeft(find.text('Can you deliver by 7pm?')).dy),
    );
    expect(find.text('Priya Nair'), findsOneWidget);
    expect(find.text('Aman Verma'), findsOneWidget);
    expect(find.text('Inquiry'), findsOneWidget);
    expect(find.text('Sneha Verma'), findsOneWidget);
    expect(find.text('Suresh Kumar'), findsOneWidget);
    expect(find.text('Vikas Patel'), findsOneWidget);
    expect(find.byType(CustomerAvatar), findsNWidgets(6));
    expect(find.text('14m'), findsOneWidget);
  });

  testWidgets('unread filter hides system alert and read chats', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MessagesScreen()),
      ),
    );

    await tester.tap(find.byKey(const Key('messages_filter_unread')));
    await tester.pumpAndSettle();

    expect(find.text('Nazdikwala System'), findsNothing);
    expect(find.text('Rahul Sharma'), findsOneWidget);
    expect(find.text('Priya Nair'), findsOneWidget);
    expect(find.text('Aman Verma'), findsNothing);
  });

  testWidgets('search narrows customer threads', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MessagesScreen()),
      ),
    );

    await tester.enterText(find.byKey(const Key('messages_search')), 'aman');
    await tester.pumpAndSettle();

    expect(find.text('Aman Verma'), findsOneWidget);
    expect(find.text('Rahul Sharma'), findsNothing);
  });

  testWidgets('shows empty state when there are no threads', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MessagesScreen(threads: []),
        ),
      ),
    );

    expect(find.text('No messages yet'), findsOneWidget);
    expect(find.text('Customer Chats & Alerts'), findsOneWidget);
    expect(find.byKey(const Key('messages_filter_all')), findsOneWidget);
    expect(find.byKey(const Key('messages_filter_unread')), findsOneWidget);
  });

  testWidgets('filter chips stay visible when a filter has no matches',
      (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MessagesScreen(
            threads: [
              MessageThread(
                id: 'read-chat',
                title: 'Read Customer',
                preview: 'Hello',
                timeLabel: 'now',
                kind: MessageThreadKind.customerChat,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Read Customer'), findsOneWidget);

    await tester.tap(find.byKey(const Key('messages_filter_unread')));
    await tester.pumpAndSettle();

    expect(find.text('Read Customer'), findsNothing);
    expect(find.text('No messages yet'), findsOneWidget);
    expect(find.byKey(const Key('messages_filter_all')), findsOneWidget);
    expect(find.byKey(const Key('messages_filter_unread')), findsOneWidget);
    expect(find.byKey(const Key('messages_filter_alerts')), findsOneWidget);
    expect(find.byKey(const Key('messages_filter_orders')), findsOneWidget);

    await tester.tap(find.byKey(const Key('messages_filter_all')));
    await tester.pumpAndSettle();

    expect(find.text('Read Customer'), findsOneWidget);
    expect(find.text('No messages yet'), findsNothing);
  });

  testWidgets('thread tap callback fires', (tester) async {
    setPhoneSize(tester);

    MessageThread? tapped;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessagesScreen(
            onThreadTap: (thread) => tapped = thread,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Rahul Sharma'));
    await tester.pumpAndSettle();

    expect(tapped?.id, 'rahul');
    expect(tapped?.isUnread, isTrue);
  });

  testWidgets('messages tab opens Customer Chats & Alerts in shell',
      (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(initialTab: VendorNavItem.messages),
    );

    expect(find.text('Customer Chats & Alerts'), findsOneWidget);
    expect(find.text('Nazdikwala System'), findsOneWidget);
    expect(find.text('Messages'), findsWidgets);
  });
}
