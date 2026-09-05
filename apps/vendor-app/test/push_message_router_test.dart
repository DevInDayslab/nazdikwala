import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/notifications/data/push_message_router.dart';

void main() {
  test('extracts orderId for vendor order pushes', () {
    expect(
      VendorPushMessageRouter.orderIdFromData({'orderId': 'ord-22'}),
      'ord-22',
    );
  });

  test('ignores payloads without an order', () {
    expect(VendorPushMessageRouter.orderIdFromData({}), isNull);
  });
}
