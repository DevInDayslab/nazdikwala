import 'package:customer_app/features/orders/data/orders_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pickup tracker has no out for delivery step', () {
    final steps = customerFulfillmentSteps(
      activityType: OrderActivityType.pickup,
      needsPreparation: false,
    );
    expect(
      steps.map((step) => step.stage),
      [
        OrderStage.initiated,
        OrderStage.confirmed,
        OrderStage.packing,
        OrderStage.delivered,
      ],
    );
    expect(steps.map((step) => step.label), isNot(contains('Out for Delivery')));
    expect(steps.last.label, 'Picked up');
    expect(steps[2].label, 'Ready for pickup');
  });

  test('food delivery keeps preparing and out for delivery', () {
    final steps = customerFulfillmentSteps(
      activityType: OrderActivityType.delivery,
      needsPreparation: true,
    );
    expect(
      steps.map((step) => step.stage),
      [
        OrderStage.initiated,
        OrderStage.confirmed,
        OrderStage.packing,
        OrderStage.outForDelivery,
        OrderStage.delivered,
      ],
    );
  });
}
