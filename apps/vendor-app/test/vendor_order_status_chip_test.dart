import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/orders/domain/order_details.dart';
import 'package:vendor_app/features/orders/domain/vendor_order.dart';

void main() {
  test('CONFIRMED direct UPI pending shows awaiting payment chip', () {
    final chip = resolveVendorOrderStatusChip(
      status: VendorListOrderStatus.preparing,
      orderStatus: 'CONFIRMED',
      paymentMode: 'DIRECT_UPI',
      paymentStatus: 'PENDING',
      needsPreparation: false,
      isPickup: true,
    );
    expect(chip.label, 'AWAITING PAYMENT');
    expect(chip.style, VendorOrderStatusChipStyle.awaitingPayment);
  });

  test('CONFIRMED without preparation uses ready for pickup chip', () {
    final chip = resolveVendorOrderStatusChip(
      status: VendorListOrderStatus.preparing,
      orderStatus: 'CONFIRMED',
      paymentMode: 'RAZORPAY',
      paymentStatus: 'PAID',
      needsPreparation: false,
      isPickup: true,
    );
    expect(chip.label, 'READY FOR PICKUP');
  });

  test('PACKING without preparation uses ready for pickup chip', () {
    final chip = resolveVendorOrderStatusChip(
      status: VendorListOrderStatus.preparing,
      orderStatus: 'PACKING',
      needsPreparation: false,
      isPickup: true,
    );
    expect(chip.label, 'READY FOR PICKUP');
    expect(chip.style, VendorOrderStatusChipStyle.readyForPickup);
  });

  test('CONFIRMED maps to accepted fulfillment step', () {
    expect(
      OrderDetails.stepForOrderStatus('CONFIRMED'),
      OrderFulfillmentStep.accepted,
    );
  });
}
