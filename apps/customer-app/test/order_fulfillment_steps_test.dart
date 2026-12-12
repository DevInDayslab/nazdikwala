import 'package:customer_app/features/orders/data/orders_api_models.dart';
import 'package:customer_app/features/orders/data/orders_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pickup tracker has no out for delivery step', () {
    final steps = customerFulfillmentSteps(
      activityType: OrderActivityType.pickup,
      needsPreparation: false,
    );
    expect(steps.map((step) => step.stage), [
      OrderStage.initiated,
      OrderStage.confirmed,
      OrderStage.packing,
      OrderStage.delivered,
    ]);
    expect(
      steps.map((step) => step.label),
      isNot(contains('Out for Delivery')),
    );
    expect(steps.last.label, 'Picked up');
    expect(steps[2].label, 'Ready for pickup');
  });

  test('pickup past orders say picked up not delivered', () {
    final completed = OrdersApiMapper.toPastOrder({
      'id': 'o1',
      'vendorId': 'v1',
      'vendorName': 'Saksham Store',
      'orderStatus': 'COMPLETED',
      'fulfillmentType': 'SELF_PICKUP',
      'totalAmountMinor': 9000,
      'createdAt': '2026-09-18T00:00:00.000Z',
    });
    expect(completed.resolvedStatusMessage, 'Picked up');

    final delivered = OrdersApiMapper.toPastOrder({
      'id': 'o2',
      'vendorId': 'v1',
      'vendorName': 'Saksham Store',
      'orderStatus': 'DELIVERED',
      'fulfillmentType': 'SELF_PICKUP',
      'totalAmountMinor': 9000,
      'createdAt': '2026-09-18T00:00:00.000Z',
    });
    expect(delivered.resolvedStatusMessage, 'Picked up');

    final homeDelivery = OrdersApiMapper.toPastOrder({
      'id': 'o3',
      'vendorId': 'v1',
      'vendorName': 'Saksham Store',
      'orderStatus': 'DELIVERED',
      'fulfillmentType': 'VENDOR_DELIVERY',
      'totalAmountMinor': 9000,
      'createdAt': '2026-09-18T00:00:00.000Z',
    });
    expect(homeDelivery.resolvedStatusMessage, 'Delivered');
  });

  test('retail delivery skips preparing', () {
    final steps = customerFulfillmentSteps(
      activityType: OrderActivityType.delivery,
      needsPreparation: false,
    );
    expect(steps.map((step) => step.stage), [
      OrderStage.initiated,
      OrderStage.confirmed,
      OrderStage.outForDelivery,
      OrderStage.delivered,
    ]);
    expect(steps.map((step) => step.label), isNot(contains('Packing')));
  });

  test('progress connectors only span completed transitions', () {
    expect(customerFulfillmentLeadingConnector(0, 1), isFalse);
    expect(customerFulfillmentTrailingConnector(0, 1, 4), isTrue);
    expect(customerFulfillmentLeadingConnector(1, 1), isTrue);
    expect(customerFulfillmentTrailingConnector(1, 1, 4), isFalse);
    expect(customerFulfillmentTrailingConnector(0, 0, 4), isFalse);
    expect(customerFulfillmentTrailingConnector(2, 3, 4), isTrue);
  });

  test('food delivery keeps preparing and out for delivery', () {
    final steps = customerFulfillmentSteps(
      activityType: OrderActivityType.delivery,
      needsPreparation: true,
    );
    expect(steps.map((step) => step.stage), [
      OrderStage.initiated,
      OrderStage.confirmed,
      OrderStage.packing,
      OrderStage.outForDelivery,
      OrderStage.delivered,
    ]);
  });
}
