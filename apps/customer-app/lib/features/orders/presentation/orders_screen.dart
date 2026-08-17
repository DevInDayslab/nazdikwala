import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/orders_provider.dart';
import '../data/orders_mock_data.dart';
import '../data/orders_models.dart';
import 'widgets/active_orders_widgets.dart';
import 'widgets/orders_shared_widgets.dart';
import 'widgets/past_orders_widgets.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  OrdersTab _selectedTab = OrdersTab.active;
  PastOrderFilter _pastFilter = PastOrderFilter.all;

  List<PastOrder> get _filteredPastOrders {
    final orders = OrdersMockData.pastOrders;
    final now = DateTime.now();

    return switch (_pastFilter) {
      PastOrderFilter.all => orders,
      PastOrderFilter.thisMonth => orders.where((order) {
          return order.date.year == now.year && order.date.month == now.month;
        }).toList(),
      PastOrderFilter.delivered => orders
          .where((order) => order.status == PastOrderStatus.delivered)
          .toList(),
      PastOrderFilter.cancelled => orders
          .where((order) => order.status == PastOrderStatus.cancelled)
          .toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final ordersState = ref.watch(ordersProvider);
    final activeCount = ordersState.activeOrders
        .where((order) => order.currentStage != OrderStage.delivered)
        .length;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OrdersHeader(
              subtitle: _selectedTab == OrdersTab.active
                  ? '$activeCount in progress'
                  : '',
            ),
            VGapPx(16),
            OrdersTabSwitcher(
              selected: _selectedTab,
              onChanged: (tab) => setState(() => _selectedTab = tab),
            ),
            VGapPx(16),
            Expanded(
              child: _selectedTab == OrdersTab.active
                  ? _ActiveOrdersTab(
                      orders: ordersState.activeOrders,
                      onHelp: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Help coming soon')),
                        );
                      },
                    )
                  : _PastOrdersTab(
                      stats: OrdersMockData.pastOrdersStats,
                      orders: _filteredPastOrders,
                      selectedFilter: _pastFilter,
                      onFilterSelected: (filter) {
                        setState(() => _pastFilter = filter);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveOrdersTab extends StatelessWidget {
  const _ActiveOrdersTab({
    required this.orders,
    required this.onHelp,
  });

  final List<ActiveOrder> orders;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Text(
          'No active orders',
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: context.r.sp(14),
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(child: ActiveOrdersList(orders: orders)),
        VGapPx(12),
        OrdersHelpButton(onTap: onHelp),
        VGapPx(12),
      ],
    );
  }
}

class _PastOrdersTab extends StatelessWidget {
  const _PastOrdersTab({
    required this.stats,
    required this.orders,
    required this.selectedFilter,
    required this.onFilterSelected,
  });

  final PastOrdersStats stats;
  final List<PastOrder> orders;
  final PastOrderFilter selectedFilter;
  final ValueChanged<PastOrderFilter> onFilterSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PastOrdersStatsCard(stats: stats),
        VGapPx(14),
        PastOrdersFilterChips(
          selected: selectedFilter,
          onSelected: onFilterSelected,
        ),
        VGapPx(14),
        Expanded(
          child: orders.isEmpty
              ? Center(
                  child: Text(
                    'No orders found',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: context.r.sp(14),
                    ),
                  ),
                )
              : PastOrdersList(
                  orders: orders,
                  onReorder: (_) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Reorder coming soon')),
                    );
                  },
                  onInvoice: (_) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Invoice download coming soon'),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
