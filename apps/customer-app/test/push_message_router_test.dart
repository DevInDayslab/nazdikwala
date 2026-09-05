import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/features/notifications/data/push_message_router.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('routes order pushes to order detail', () {
    expect(
      PushMessageRouter.routeForData({'orderId': 'ord-1'}),
      AppRoutes.orderDetailPath('ord-1'),
    );
  });

  test('routes ticket pushes to ticket detail', () {
    expect(
      PushMessageRouter.routeForData({'ticketId': 'tkt-9'}),
      AppRoutes.ticketDetailPath('tkt-9'),
    );
  });

  test('falls back to inbox', () {
    expect(PushMessageRouter.routeForData({}), AppRoutes.profileInbox);
  });
}
