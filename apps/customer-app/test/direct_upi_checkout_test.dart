import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/features/cart/data/checkout_mock_data.dart';
import 'package:customer_app/features/cart/data/checkout_order_models.dart';
import 'package:customer_app/features/cart/data/direct_upi.dart';
import 'package:customer_app/features/cart/presentation/widgets/checkout_confirmation_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  test('builds a URL-encoded UPI pay deep link', () {
    final uri = buildUpiPayUri(
      vendorUpiId: 'shop@upi',
      vendorName: 'Punjabi Dhaba',
      amountMajor: '249.00',
      orderNumber: 'NW-1001',
    );

    expect(uri.scheme, 'upi');
    expect(uri.host, 'pay');
    expect(uri.queryParameters['pa'], 'shop@upi');
    expect(uri.queryParameters['pn'], 'Punjabi Dhaba');
    expect(uri.queryParameters['am'], '249.00');
    expect(uri.queryParameters['tn'], 'Order-NW-1001');
    expect(uri.queryParameters['cu'], 'INR');
    expect(uri.toString(), contains('pa=shop%40upi'));
    expect(uri.toString(), contains('tn=Order-NW-1001'));
  });

  test('order payment unlocks only after vendor acceptance', () {
    const pending = CheckoutOrderDetail(
      id: 'o1',
      orderNumber: 'NW-1',
      vendorId: 'v1',
      vendorName: 'Shop A',
      orderStatus: 'PENDING_VENDOR_ACCEPTANCE',
      paymentStatus: 'PENDING',
      paymentMode: 'DIRECT_UPI',
      totalAmountMinor: 24900,
      actions: ['await_vendor_acceptance'],
    );
    expect(pending.isAwaitingAcceptance, isTrue);
    expect(pending.isPaymentUnlocked, isFalse);
    expect(pending.hasMarkedPaid, isFalse);

    const accepted = CheckoutOrderDetail(
      id: 'o1',
      orderNumber: 'NW-1',
      vendorId: 'v1',
      vendorName: 'Shop A',
      orderStatus: 'CONFIRMED',
      paymentStatus: 'PENDING',
      paymentMode: 'DIRECT_UPI',
      totalAmountMinor: 24900,
      actions: ['open_upi_app', 'mark_payment_sent'],
    );
    expect(accepted.isPaymentUnlocked, isTrue);
    expect(accepted.hasMarkedPaid, isFalse);

    const marked = CheckoutOrderDetail(
      id: 'o1',
      orderNumber: 'NW-1',
      vendorId: 'v1',
      vendorName: 'Shop A',
      orderStatus: 'CONFIRMED',
      paymentStatus: 'CUSTOMER_MARKED_PAID',
      paymentMode: 'DIRECT_UPI',
      totalAmountMinor: 24900,
      actions: ['await_vendor_payment_confirmation'],
    );
    expect(marked.isPaymentUnlocked, isFalse);
    expect(marked.hasMarkedPaid, isTrue);
    expect(marked.isPaymentVerificationPending, isTrue);
  });

  test('vendor A and vendor B payment states stay independent', () {
    const vendorA = CheckoutOrderDetail(
      id: 'order-a',
      orderNumber: 'NW-A',
      vendorId: 'vendor-a',
      vendorName: 'Shop A',
      orderStatus: 'CONFIRMED',
      paymentStatus: 'CUSTOMER_MARKED_PAID',
      paymentMode: 'DIRECT_UPI',
      totalAmountMinor: 10000,
      actions: [],
    );
    const vendorB = CheckoutOrderDetail(
      id: 'order-b',
      orderNumber: 'NW-B',
      vendorId: 'vendor-b',
      vendorName: 'Shop B',
      orderStatus: 'REJECTED',
      paymentStatus: 'PENDING',
      paymentMode: 'DIRECT_UPI',
      totalAmountMinor: 20000,
      actions: [],
    );

    expect(vendorA.isPaymentVerificationPending, isTrue);
    expect(vendorA.isRejected, isFalse);
    expect(vendorB.isRejected, isTrue);
    expect(vendorB.isPaymentUnlocked, isFalse);
    expect(vendorA.id, isNot(vendorB.id));
    expect(vendorA.vendorId, isNot(vendorB.vendorId));
  });

  test('parses wrapped create-order responses and optional screenshot id', () {
    final order = CheckoutOrderDetail.fromApi({
      'order': {
        'id': '11111111-1111-4111-8111-111111111111',
        'orderNumber': 'NW-9',
        'vendorId': '22222222-2222-4222-8222-222222222222',
        'vendorName': 'Shop',
        'orderStatus': 'PENDING_VENDOR_ACCEPTANCE',
        'paymentStatus': 'PENDING',
        'paymentMode': 'DIRECT_UPI',
        'totalAmountMinor': 5000,
      },
      'actions': ['await_vendor_acceptance'],
    });

    expect(order.id, '11111111-1111-4111-8111-111111111111');
    expect(order.isAwaitingAcceptance, isTrue);
    expect(order.actions, contains('await_vendor_acceptance'));

    final confirmation = CheckoutPaymentConfirmation.fromJson({
      'status': 'CUSTOMER_MARKED_PAID',
      'screenshotAssetId': null,
    });
    expect(confirmation.screenshotAssetId, isNull);
  });

  test('Razorpay pay now is available while awaiting shop acceptance', () {
    const pending = CheckoutOrderDetail(
      id: 'o-rzp',
      orderNumber: 'NW-R',
      vendorId: 'v1',
      vendorName: 'Shop A',
      orderStatus: 'PENDING_VENDOR_ACCEPTANCE',
      paymentStatus: 'PENDING',
      paymentMode: 'RAZORPAY',
      totalAmountMinor: 24900,
      actions: ['pay_now', 'await_vendor_acceptance'],
    );
    expect(pending.isRazorpay, isTrue);
    expect(pending.canPayRazorpay, isTrue);
    expect(pending.isPaymentUnlocked, isFalse);

    const captured = CheckoutOrderDetail(
      id: 'o-rzp',
      orderNumber: 'NW-R',
      vendorId: 'v1',
      vendorName: 'Shop A',
      orderStatus: 'PENDING_VENDOR_ACCEPTANCE',
      paymentStatus: 'CAPTURED',
      paymentMode: 'RAZORPAY',
      totalAmountMinor: 24900,
      actions: ['await_vendor_acceptance'],
    );
    expect(captured.canPayRazorpay, isFalse);
    expect(captured.hasMarkedPaid, isTrue);

    const cod = CheckoutOrderDetail(
      id: 'o-cod',
      orderNumber: 'NW-C',
      vendorId: 'v1',
      vendorName: 'Shop A',
      orderStatus: 'PENDING_VENDOR_ACCEPTANCE',
      paymentStatus: 'PENDING',
      paymentMode: 'COD',
      totalAmountMinor: 24900,
      actions: ['await_vendor_acceptance'],
    );
    expect(cod.isCod, isTrue);
    expect(cod.canPayRazorpay, isFalse);
    expect(cod.isPaymentUnlocked, isFalse);
  });

  test('resolves relative UPI QR media paths for Image.network', () {
    final instructions = DirectUpiInstructions.fromJson({
      'orderId': 'o1',
      'upiId': 'shop@upi',
      'deepLink': 'upi://pay',
      'amountMinor': 10000,
      'upiQrUrl': '/v1/media/abc/content',
    });
    expect(
      instructions.upiQrUrl,
      '${AppConfig.apiBaseUrl}/v1/media/abc/content',
    );
  });

  test('keeps absolute UPI QR URLs unchanged', () {
    final instructions = DirectUpiInstructions.fromJson({
      'orderId': 'o1',
      'upiId': 'shop@upi',
      'deepLink': 'upi://pay',
      'amountMinor': 10000,
      'upiQrUrl': 'https://cdn.example.com/qr.png',
    });
    expect(instructions.upiQrUrl, 'https://cdn.example.com/qr.png');
  });

  testWidgets('token payment card omits QR tab when vendor has no QR', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConfirmationTokenPaymentCard(
            selectedTab: SellerTokenPaymentTab.upi,
            onTabSelected: (_) {},
            upiId: 'shop@upi',
            bankDetails: '',
            tokenAmount: 13,
            onCopyUpi: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('QR Code'), findsNothing);
    expect(find.text('shop@upi'), findsOneWidget);
  });

  testWidgets('token payment card shows QR tab when vendor uploaded QR', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConfirmationTokenPaymentCard(
            selectedTab: SellerTokenPaymentTab.upi,
            onTabSelected: (_) {},
            upiId: 'shop@upi',
            bankDetails: '',
            tokenAmount: 13,
            onCopyUpi: () {},
            qrUrl: 'https://cdn.example.com/qr.png',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('QR Code'), findsOneWidget);
    expect(find.text('UPI'), findsOneWidget);
  });
}
