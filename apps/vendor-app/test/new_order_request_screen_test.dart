import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/core/widgets/customer_avatar.dart';
import 'package:vendor_app/features/orders/domain/new_order_request.dart';
import 'package:vendor_app/features/orders/presentation/new_order_request_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('renders new order request preview content', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: NewOrderRequestScreen()),
    );

    expect(find.text('NEW ORDER REQUEST'), findsOneWidget);
    expect(find.text('04:32'), findsOneWidget);
    expect(find.text('Rahul Sharma'), findsOneWidget);
    expect(find.byType(CustomerAvatar), findsOneWidget);
    expect(find.text('1.2 km away'), findsOneWidget);
    expect(find.text('+91 98123 44556'), findsOneWidget);
    expect(find.text('₹450'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('ORDER SUMMARY'), findsOneWidget);
    expect(find.text('2x Paneer Butter Masala'), findsOneWidget);
    expect(find.text('₹320'), findsOneWidget);
    expect(find.text('4x Tandoori Roti'), findsOneWidget);
    expect(find.text('₹80'), findsOneWidget);
    expect(find.text('Taxes & charges'), findsOneWidget);
    expect(find.text('₹50'), findsOneWidget);
    expect(
      find.text('Shop No. 12, MP Nagar Zone 2, near Bus Stand, Bhopal'),
      findsOneWidget,
    );
    expect(find.text('Reject'), findsOneWidget);
    expect(find.text('Accept Order'), findsOneWidget);
  });

  testWidgets('accept and reject callbacks fire', (tester) async {
    setPhoneSize(tester);

    var accepted = false;
    var rejected = false;

    await tester.pumpWidget(
      MaterialApp(
        home: NewOrderRequestScreen(
          onAccept: () => accepted = true,
          onReject: () => rejected = true,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('accept_order_button')));
    await tester.pump();
    expect(accepted, isTrue);

    await tester.tap(find.byKey(const Key('reject_order_button')));
    await tester.pump();
    expect(rejected, isTrue);
  });

  testWidgets('call chat and whatsapp callbacks fire', (tester) async {
    setPhoneSize(tester);

    String? called;
    NewOrderRequest? chatted;
    String? messaged;

    await tester.pumpWidget(
      MaterialApp(
        home: NewOrderRequestScreen(
          onCall: (phone) async => called = phone,
          onChat: (request) async => chatted = request,
          onWhatsApp: (phone) async => messaged = phone,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('new_order_call')));
    await tester.pump();
    expect(called, NewOrderRequest.preview.phoneE164);

    await tester.tap(find.byKey(const Key('new_order_chat')));
    await tester.pump();
    expect(chatted, NewOrderRequest.preview);

    await tester.tap(find.byKey(const Key('new_order_whatsapp')));
    await tester.pump();
    expect(messaged, NewOrderRequest.preview.phoneE164);
  });
}
