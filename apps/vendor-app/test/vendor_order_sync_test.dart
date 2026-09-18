import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/orders/application/vendor_order_sync.dart';
import 'package:vendor_app/features/orders/domain/vendor_order.dart';
import 'package:vendor_app/features/orders/domain/vendor_order_api.dart';

VendorOrderApiDetail _detail({
  required String id,
  required String status,
  String orderNumber = 'NW-1',
}) {
  return VendorOrderApiDetail(
    summary: VendorOrderApiSummary(
      id: id,
      orderNumber: orderNumber,
      orderStatus: status,
      fulfillmentType: 'VENDOR_DELIVERY',
      totalAmountMinor: 10000,
      customerName: 'Rahul',
      itemCount: 1,
      itemSummaries: const ['1x Milk'],
    ),
    items: const [
      VendorOrderApiLineItem(
        name: 'Milk',
        quantity: 1,
        lineTotalMinor: 10000,
      ),
    ],
  );
}

void main() {
  test('moves a pending order into active without refetching lists', () {
    final pending = _detail(id: 'o1', status: 'PENDING_VENDOR_ACCEPTANCE');
    var state = applyVendorOrderToState(const VendorOrdersState(), pending);

    expect(state.pending.single.id, 'o1');
    expect(state.active, isEmpty);
    expect(state.completed, isEmpty);

    state = applyVendorOrderToState(
      state,
      _detail(id: 'o1', status: 'CONFIRMED'),
    );

    expect(state.pending, isEmpty);
    expect(state.active.single.id, 'o1');
    expect(state.active.single.status, VendorListOrderStatus.preparing);
    expect(state.completed, isEmpty);
    expect(state.orderDetailsById['o1']?.summary.orderStatus, 'CONFIRMED');
  });

  test('buckets reject into completed and keeps other pending orders', () {
    var state = applyVendorOrderToState(
      const VendorOrdersState(),
      _detail(id: 'keep', status: 'PENDING_VENDOR_ACCEPTANCE', orderNumber: 'NW-2'),
    );
    state = applyVendorOrderToState(
      state,
      _detail(id: 'drop', status: 'PENDING_VENDOR_ACCEPTANCE', orderNumber: 'NW-3'),
    );
    state = applyVendorOrderToState(
      state,
      _detail(id: 'drop', status: 'REJECTED', orderNumber: 'NW-3'),
    );

    expect(state.pending.single.id, 'keep');
    expect(state.completed.single.id, 'drop');
    expect(state.completed.single.status, VendorListOrderStatus.rejected);
  });
}
