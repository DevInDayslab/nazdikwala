import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/orders_provider.dart';
import '../data/orders_filters.dart';
import '../data/orders_mock_data.dart';
import '../data/orders_models.dart';
import 'order_detail_navigation.dart';
import 'rate_order_navigation.dart';
import 'widgets/active_orders_widgets.dart';
import 'widgets/orders_shared_widgets.dart';
import 'widgets/past_orders_widgets.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  OrderCategoryFilter _filter = OrderCategoryFilter.all;
  bool _showBanner = true;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordersState = ref.watch(ordersProvider);
    final activeOrders = OrdersFilters.active(
      ordersState.activeOrders,
      _filter,
    );
    final pastOrders = OrdersFilters.past(OrdersMockData.pastOrders, _filter);
    final isEmpty = activeOrders.isEmpty && pastOrders.isEmpty;
    final hasLiveDelivery = ordersState.activeOrders.any(
      (order) => order.currentStage == OrderStage.outForDelivery,
    );

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.homeNavActive.withValues(alpha: 0.06),
                  AppColors.homeBg,
                ],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  OrdersHeader(onHelp: () => _showMessage('Help coming soon')),
                  OrdersCategoryTabs(
                    selected: _filter,
                    onSelected: (filter) {
                      setState(() => _filter = filter);
                    },
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                if (isEmpty)
                  const OrdersEmptyState(message: 'No orders found')
                else
                  CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(child: VGapPx(8)),
                      if (activeOrders.isNotEmpty) ...[
                        const SliverToBoxAdapter(
                          child: _SectionLabel(label: 'In progress'),
                        ),
                        ActiveOrdersSliver(
                          orders: activeOrders,
                          onHelp: (_) => _showMessage('Help coming soon'),
                          onRate: (order) => openRateOrder(order.id),
                          onReorder: (_) => _showMessage('Reorder coming soon'),
                          onOpen: (order) => openOrderDetail(order.id),
                        ),
                        SliverToBoxAdapter(child: VGapPx(18)),
                      ],
                      if (pastOrders.isNotEmpty) ...[
                        if (activeOrders.isNotEmpty)
                          const SliverToBoxAdapter(
                            child: _SectionLabel(label: 'Earlier'),
                          ),
                        PastOrdersList(
                          orders: pastOrders,
                          onReorder: (_) => _showMessage('Reorder coming soon'),
                          onRate: (order) => openRateOrder(order.id),
                          onOpen: (order) => openOrderDetail(order.id),
                        ),
                      ],
                      SliverToBoxAdapter(child: VGapPx(_showBanner ? 92 : 28)),
                    ],
                  ),
                if (_showBanner)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: OrdersPromoBanner(
                      message: hasLiveDelivery
                          ? 'Your order is out for delivery'
                          : 'Need help with an order?',
                      actionLabel: hasLiveDelivery ? 'Track' : 'Help',
                      onAction: () {
                        _showMessage(
                          hasLiveDelivery
                              ? 'Tracking is on this page'
                              : 'Help coming soon',
                        );
                      },
                      onClose: () => setState(() => _showBanner = false),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: r.rh(10)),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: r.sp(13),
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}
