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
    expect(find.text('Merchant delivery'), findsOneWidget);
    expect(find.text('1.2 km away'), findsOneWidget);
    expect(find.text('Customer is 1.2 km from your shop'), findsOneWidget);
    expect(find.byKey(const Key('accept_order_distance')), findsOneWidget);
    expect(find.text('+91 98123 44556'), findsOneWidget);
    expect(find.text('₹490'), findsOneWidget);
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
    expect(find.text('DELIVERY CHARGE'), findsOneWidget);
    expect(find.byKey(const Key('accept_delivery_charge_field')), findsOneWidget);
    expect(find.text('40'), findsOneWidget);
    expect(
      find.text('Shop No. 12, MP Nagar Zone 2, near Bus Stand, Bhopal'),
      findsOneWidget,
    );
    expect(find.text('Reject'), findsOneWidget);
    expect(find.text('Accept Order'), findsOneWidget);
  });

  testWidgets('accept and reject callbacks fire', (tester) async {
    setPhoneSize(tester);

    var acceptedFee = -1;
    var rejected = false;

    await tester.pumpWidget(
      MaterialApp(
        home: NewOrderRequestScreen(
          onAccept: (fee) async => acceptedFee = fee,
          onReject: () => rejected = true,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('accept_order_button')));
    await tester.pump();
    expect(acceptedFee, 4000);

    await tester.tap(find.byKey(const Key('reject_order_button')));
    await tester.pump();
    expect(rejected, isTrue);
  });

  testWidgets('editing delivery charge updates total and accept payload',
      (tester) async {
    setPhoneSize(tester);

    var acceptedFee = -1;

    await tester.pumpWidget(
      MaterialApp(
        home: NewOrderRequestScreen(
          onAccept: (fee) async => acceptedFee = fee,
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('accept_delivery_charge_field')),
      '99',
    );
    await tester.pump();

    expect(find.text('₹549'), findsOneWidget);

    await tester.tap(find.byKey(const Key('accept_order_button')));
    await tester.pump();
    expect(acceptedFee, 9900);
  });

  testWidgets('pickup hides delivery charge editor', (tester) async {
    setPhoneSize(tester);

    const pickup = NewOrderRequest(
      customerName: 'Rahul Sharma',
      customerInitials: 'RS',
      distanceLabel: 'Distance unavailable',
      phoneLabel: '+91 98123 44556',
      phoneE164: '+919812344556',
      totalLabel: '₹400',
      items: [
        NewOrderLineItem(
          quantity: 1,
          name: 'Paneer Butter Masala',
          priceLabel: '₹400',
        ),
      ],
      taxesLabel: '₹0',
      deliveryAddress: 'Customer will pick up at your shop',
      acceptWindow: Duration(minutes: 4),
      fulfillmentType: 'SELF_PICKUP',
    );

    await tester.pumpWidget(
      const MaterialApp(home: NewOrderRequestScreen(request: pickup)),
    );

    expect(find.text('DELIVERY CHARGE'), findsNothing);
    expect(find.byKey(const Key('accept_delivery_charge_field')), findsNothing);
    expect(find.text('Self-pickup'), findsOneWidget);
    expect(find.text('Customer will collect from your shop'), findsOneWidget);
    expect(find.text('Customer will pick up at your shop'), findsOneWidget);
    expect(find.text('Address not available'), findsNothing);
    expect(find.text('Distance unavailable'), findsNothing);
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
