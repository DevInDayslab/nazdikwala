import 'orders_models.dart';

sealed class OrderListEntry {}

class ActiveOrderEntry extends OrderListEntry {
  ActiveOrderEntry(this.order);

  final ActiveOrder order;
}

class PastOrderEntry extends OrderListEntry {
  PastOrderEntry(this.order);

  final PastOrder order;
}

sealed class OrdersListItem {}

class OrdersSectionHeaderItem extends OrdersListItem {
  OrdersSectionHeaderItem(this.title, {this.subtitle});

  final String title;
  final String? subtitle;
}

class OrdersEntryItem extends OrdersListItem {
  OrdersEntryItem(this.entry);

  final OrderListEntry entry;
}

List<OrderListEntry> buildSortedOrderList({
  required List<ActiveOrder> activeOrders,
  required List<PastOrder> pastOrders,
  OrdersFilter filter = OrdersFilter.all,
  String searchQuery = '',
}) {
  final query = searchQuery.trim().toLowerCase();
  final entries = <OrderListEntry>[];

  final inProgress = activeOrders
      .where((order) => order.currentStage != OrderStage.delivered)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  final completed = <({DateTime time, OrderListEntry entry})>[];

  for (final order in activeOrders.where(
    (order) => order.currentStage == OrderStage.delivered,
  )) {
    completed.add((
      time: order.createdAt,
      entry: ActiveOrderEntry(order),
    ));
  }

  for (final order in pastOrders) {
    completed.add((
      time: order.date,
      entry: PastOrderEntry(order),
    ));
  }

  completed.sort((a, b) => b.time.compareTo(a.time));

  switch (filter) {
    case OrdersFilter.all:
      entries.addAll(inProgress.map(ActiveOrderEntry.new));
      entries.addAll(completed.map((item) => item.entry));
    case OrdersFilter.inProgress:
      entries.addAll(inProgress.map(ActiveOrderEntry.new));
    case OrdersFilter.delivered:
      entries.addAll(
        completed
            .where((item) => _isDeliveredEntry(item.entry))
            .map((item) => item.entry),
      );
    case OrdersFilter.cancelled:
      entries.addAll(
        completed
            .where((item) => _isCancelledEntry(item.entry))
            .map((item) => item.entry),
      );
  }

  if (query.isEmpty) {
    return entries;
  }

  return entries.where((entry) => _matchesSearch(entry, query)).toList();
}

List<OrdersListItem> buildOrdersListItems(List<OrderListEntry> entries) {
  final items = <OrdersListItem>[];
  var addedInProgressHeader = false;
  var addedHistoryHeader = false;

  for (final entry in entries) {
    final isInProgress = entry is ActiveOrderEntry &&
        entry.order.currentStage != OrderStage.delivered;

    if (isInProgress && !addedInProgressHeader) {
      items.add(OrdersSectionHeaderItem('On the way'));
      addedInProgressHeader = true;
    }

    if (!isInProgress && !addedHistoryHeader) {
      items.add(
        OrdersSectionHeaderItem(
          'Order history',
          subtitle: 'Delivered and cancelled orders',
        ),
      );
      addedHistoryHeader = true;
    }

    items.add(OrdersEntryItem(entry));
  }

  return items;
}

bool _isDeliveredEntry(OrderListEntry entry) {
  return switch (entry) {
    ActiveOrderEntry(:final order) =>
      order.currentStage == OrderStage.delivered,
    PastOrderEntry(:final order) => order.status == PastOrderStatus.delivered,
  };
}

bool _isCancelledEntry(OrderListEntry entry) {
  return entry is PastOrderEntry &&
      entry.order.status == PastOrderStatus.cancelled;
}

bool _matchesSearch(OrderListEntry entry, String query) {
  return switch (entry) {
    ActiveOrderEntry(:final order) =>
      order.productName.toLowerCase().contains(query) ||
      order.sellerName.toLowerCase().contains(query) ||
      order.orderNumber.toLowerCase().contains(query),
    PastOrderEntry(:final order) =>
      order.storeName.toLowerCase().contains(query) ||
      order.id.toLowerCase().contains(query),
  };
}

int countInProgressOrders(List<ActiveOrder> activeOrders) {
  return activeOrders
      .where((order) => order.currentStage != OrderStage.delivered)
      .length;
}

String activeOrderStatusLabel(ActiveOrder order) {
  if (order.statusLabel != null && order.statusLabel!.isNotEmpty) {
    return order.statusLabel!;
  }

  return switch (order.currentStage) {
    OrderStage.initiated => 'Order placed',
    OrderStage.confirmed => 'Confirmed',
    OrderStage.packing => 'Packing',
    OrderStage.outForDelivery => 'Out for delivery',
    OrderStage.delivered => 'Delivered',
  };
}

String activeOrderStatusSubtitle(ActiveOrder order) {
  if (order.currentStage == OrderStage.outForDelivery &&
      order.etaMinutes != null) {
    return 'Arriving in ${order.etaMinutes} minutes';
  }

  if (order.currentStage == OrderStage.delivered) {
    return order.deliveredLabel ?? 'Delivered';
  }

  return 'Order #${order.orderNumber}';
}
