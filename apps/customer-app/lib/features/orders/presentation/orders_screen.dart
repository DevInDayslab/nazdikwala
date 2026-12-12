import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../home/presentation/widgets/home_bottom_nav.dart';
import '../../shell/application/customer_main_tab_provider.dart';
import '../../shell/presentation/main_tab_scope.dart';
import '../../shops/presentation/shop_catalogue_navigation.dart';
import '../application/orders_provider.dart';
import '../data/orders_filters.dart';
import '../data/orders_models.dart';
import 'order_detail_navigation.dart';
import 'widgets/active_orders_widgets.dart';
import 'widgets/orders_shared_widgets.dart';
import 'widgets/past_orders_widgets.dart';
import 'widgets/rate_order_widgets.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key, this.isTab = false});

  /// As a bottom-bar tab there is no back button, and the nav bar covers
  /// the bottom edge.
  final bool isTab;

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  OrderCategoryFilter _filter = OrderCategoryFilter.all;
  bool _showBanner = true;
  OrdersNotifier? _notifier;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(ordersProvider.notifier);
      _notifier = notifier;
      notifier.setOrdersScreenVisible(true);
    });
  }

  @override
  void dispose() {
    _notifier?.setOrdersScreenVisible(false);
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _openShopAgain(String? shopId) {
    if (shopId == null || shopId.isEmpty) {
      _showMessage('Shop is no longer available');
      return;
    }
    openShopCatalogue(context, shopId);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isTab) {
      // The tab stays alive off screen; poll only while it is showing.
      ref.listen(
        customerMainTabIndexProvider,
        (_, tab) => ref
            .read(ordersProvider.notifier)
            .setOrdersScreenVisible(tab == HomeNavItem.orders),
      );
    }
    final ordersState = ref.watch(ordersProvider);
    final pastOrders = OrdersFilters.past(
      ref.watch(pastOrdersProvider),
      _filter,
    );
    final activeOrders = OrdersFilters.active(
      ordersState.activeOrders,
      _filter,
    );
    final isEmpty = activeOrders.isEmpty && pastOrders.isEmpty;
    final hasLiveDelivery = ordersState.activeOrders.any(
      (order) => order.currentStage == OrderStage.outForDelivery,
    );

    final screen = AnnotatedRegion<SystemUiOverlayStyle>(
      // Dark status bar icons on these pale headers.
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.tile,
        body: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  OrdersHeader(
                    onHelp: () => context.push(AppRoutes.profileHelp),
                    onBack: widget.isTab ? null : () => popOrGoHome(context),
                  ),
                  OrdersCategoryTabs(
                    selected: _filter,
                    onSelected: (filter) {
                      setState(() => _filter = filter);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  if (isEmpty)
                    OrdersEmptyState(
                      message: 'No orders yet',
                      subtitle:
                          'Orders you place from nearby shops will show up here.',
                      actionLabel: 'Start shopping',
                      onAction: () => context.go(AppRoutes.home),
                    )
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
                            onHelp: (_) => context.push(AppRoutes.profileHelp),
                            onRate: (order) => showRateOrderSheet(
                              context,
                              orderId: order.id,
                              storeName: order.sellerName,
                            ),
                            onReorder: (order) => _openShopAgain(order.shopId),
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
                            onReorder: (order) => _openShopAgain(order.shopId),
                            onRate: (order) => showRateOrderSheet(
                              context,
                              orderId: order.id,
                              storeName: order.storeName,
                            ),
                            onOpen: (order) => openOrderDetail(order.id),
                          ),
                        ],
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: widget.isTab
                                ? MediaQuery.paddingOf(context).bottom + 24
                                : (_showBanner ? 92 : 28),
                          ),
                        ),
                      ],
                    ),
                  if (_showBanner && !widget.isTab)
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
                          if (hasLiveDelivery) {
                            _showMessage('Tracking is on this page');
                            return;
                          }
                          context.push(AppRoutes.profileHelp);
                        },
                        onClose: () => setState(() => _showBanner = false),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (!widget.isTab) return screen;
    return MainTabScope(tab: HomeNavItem.orders, child: screen);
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
        style: GoogleFonts.figtree(
          fontSize: r.sp(13),
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}
