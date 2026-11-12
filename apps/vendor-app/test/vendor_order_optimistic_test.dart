import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/orders/application/vendor_order_optimistic.dart';
import 'package:vendor_app/features/orders/application/vendor_order_sync.dart';
import 'package:vendor_app/features/orders/domain/vendor_order_api.dart';

void main() {
  test('optimistic accept moves order into active lists immediately', () {
    final pending = VendorOrderApiDetail(
      summary: const VendorOrderApiSummary(
        id: 'o1',
        orderNumber: 'NW-1',
        orderStatus: 'PENDING_VENDOR_ACCEPTANCE',
        fulfillmentType: 'VENDOR_DELIVERY',
        totalAmountMinor: 5000,
      ),
      items: const [],
    );
  var state = applyVendorOrderToState(const VendorOrdersState(), pending);
    final optimistic = optimisticAcceptedDetail(pending);
    state = applyVendorOrderToState(state, optimistic);

    expect(state.pending, isEmpty);
    expect(state.active.single.id, 'o1');
    expect(state.active.single.orderStatus, 'CONFIRMED');
  });
}
