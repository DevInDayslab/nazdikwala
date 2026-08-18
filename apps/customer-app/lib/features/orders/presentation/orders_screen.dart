import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/orders_provider.dart';
import '../data/orders_list_helper.dart';
import '../data/orders_mock_data.dart';
import '../data/orders_models.dart';
import 'order_track_navigation.dart';
import 'widgets/active_orders_widgets.dart';
import 'widgets/orders_shared_widgets.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  final _searchController = TextEditingController();
  OrdersFilter _selectedFilter = OrdersFilter.all;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ordersState = ref.watch(ordersProvider);
    final activeOrders = ordersState.activeOrders;
    final pastOrders = OrdersMockData.pastOrders;
    final entries = buildSortedOrderList(
      activeOrders: activeOrders,
      pastOrders: pastOrders,
      filter: _selectedFilter,
      searchQuery: _searchQuery,
    );
    final listItems = buildOrdersListItems(entries);
    final inProgressCount = countInProgressOrders(activeOrders);
    final totalCount = activeOrders.length + pastOrders.length;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OrdersHeader(
              subtitle: inProgressCount > 0
                  ? '$inProgressCount active · $totalCount total'
                  : '$totalCount orders placed',
            ),
            VGapPx(14),
            OrdersSearchBar(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
            VGapPx(12),
            OrdersFilterChips(
              selected: _selectedFilter,
              onSelected: (filter) => setState(() => _selectedFilter = filter),
            ),
            VGapPx(14),
            Expanded(
              child: entries.isEmpty
                  ? OrdersEmptyState(
                      title: _searchQuery.isNotEmpty
                          ? 'No matching orders'
                          : 'No orders in this view',
                      subtitle: _searchQuery.isNotEmpty
                          ? 'Try a different search term or filter'
                          : 'Your orders will appear here',
                    )
                  : AllOrdersList(
                      items: listItems,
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
                      onTrack: (order) => openOrderTrack(context, order.id),
                      onRate: (_) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Rate order coming soon'),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
