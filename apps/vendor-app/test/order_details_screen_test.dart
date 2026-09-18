import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/core/widgets/customer_avatar.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'package:vendor_app/features/orders/domain/order_details.dart';
import 'package:vendor_app/features/orders/domain/vendor_order.dart';
import 'package:vendor_app/features/orders/presentation/order_details_screen.dart';
import 'package:vendor_app/features/orders/presentation/rider_assignment_sheet.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('renders order details preview content', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: OrderDetailsScreen()),
    );

    expect(find.text('Order #1031'), findsOneWidget);
    expect(find.text('Priya Nair'), findsOneWidget);
    expect(find.byType(CustomerAvatar), findsOneWidget);
    expect(find.text('Merchant delivery'), findsOneWidget);
    expect(find.text('0.8 km'), findsOneWidget);
    expect(find.text('+91 98123 44556'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('2x Paneer Butter Masala'), findsOneWidget);
    expect(find.text('₹320'), findsOneWidget);
    expect(find.text('4x Tandoori Roti'), findsOneWidget);
    expect(find.text('Taxes'), findsOneWidget);
    expect(find.text('₹20'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('₹420'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('Preparing order'), findsOneWidget);
    expect(find.text('Ready for Dispatch'), findsOneWidget);
    expect(find.text('Out for Delivery'), findsOneWidget);
    expect(find.text('Mark Out for Delivery'), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
  });

  testWidgets('mark ready advances to out for delivery action', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: OrderDetailsScreen()),
    );

    final outButton = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Mark Out for Delivery'),
    );
    expect(outButton.onPressed, isNull);

    await tester.tap(find.byKey(const Key('mark_ready_for_pickup')));
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(ElevatedButton, 'Mark Out for Delivery'),
      findsOneWidget,
    );
  });

  testWidgets(
    'shop delivery shows rider sheet before dispatch',
    (tester) async {
      setPhoneSize(tester);

      await tester.pumpWidget(
        const MaterialApp(home: OrderDetailsScreen()),
      );

      await tester.tap(find.byKey(const Key('mark_ready_for_pickup')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('mark_out_for_delivery')));
      await tester.pumpAndSettle();

      expect(find.byType(RiderAssignmentSheet), findsOneWidget);
      expect(find.text('Who is delivering this order?'), findsOneWidget);
      expect(
        find.text('Shared with the customer for live tracking'),
        findsOneWidget,
      );
      expect(find.text('RIDER NAME'), findsOneWidget);
      expect(find.text('RIDER CONTACT NUMBER'), findsOneWidget);
      expect(find.text('Dispatch Order'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('rider_name_field')),
        'Aman Kumar',
      );
      await tester.enterText(
        find.byKey(const Key('rider_contact_field')),
        '9811122334',
      );
      await tester.tap(find.byKey(const Key('dispatch_order_button')));
      await tester.pumpAndSettle();

      expect(find.byType(RiderAssignmentSheet), findsNothing);
      expect(
        find.widgetWithText(ElevatedButton, 'Mark Out for Delivery'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'pickup order skips rider sheet on mark out for delivery',
    (tester) async {
      setPhoneSize(tester);

      await tester.pumpWidget(
        MaterialApp(
          home: OrderDetailsScreen(
            details: OrderDetails.preview.copyWith(
              deliveryType: VendorOrderDeliveryType.pickup,
              fulfillmentTypeCode: 'SELF_PICKUP',
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('mark_ready_for_pickup')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('mark_out_for_delivery')));
      await tester.pumpAndSettle();

      expect(find.byType(RiderAssignmentSheet), findsNothing);
      expect(find.text('Who is delivering this order?'), findsNothing);
    },
  );

  testWidgets('call and whatsapp callbacks fire', (tester) async {
    setPhoneSize(tester);

    String? called;
    String? messaged;

    await tester.pumpWidget(
      MaterialApp(
        home: OrderDetailsScreen(
          onCall: (phone) async => called = phone,
          onWhatsApp: (phone) async => messaged = phone,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('order_details_call')));
    await tester.pump();
    expect(called, OrderDetails.preview.phoneE164);

    await tester.tap(find.byKey(const Key('order_details_whatsapp')));
    await tester.pump();
    expect(messaged, OrderDetails.preview.phoneE164);
  });

  testWidgets('shows payment confirmation actions when required', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: OrderDetailsScreen(
          details: OrderDetails.preview.copyWith(
            orderId: 'preview-1031',
            orderStatus: 'CONFIRMED',
            paymentMode: 'DIRECT_UPI',
            paymentStatus: 'CUSTOMER_MARKED_PAID',
          ),
        ),
      ),
    );

    expect(find.text('PAYMENT CONFIRMATION REQUIRED'), findsOneWidget);
    expect(find.byKey(const Key('order_details_payment_received')), findsOneWidget);
    expect(find.byKey(const Key('order_details_payment_not_received')), findsOneWidget);
  });

  testWidgets('preparing order opens details from shell', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(
        shopName: 'Sharma General Store',
        initialTab: VendorNavItem.orders,
      ),
    );

    await tester.tap(find.text('Active'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('#1031 · Priya Nair'));
    await tester.pumpAndSettle();

    expect(find.byType(OrderDetailsScreen), findsOneWidget);
    expect(find.text('Order #1031'), findsOneWidget);
    expect(find.text('Ready for Dispatch'), findsOneWidget);
  });
}
