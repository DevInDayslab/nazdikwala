import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../application/orders_provider.dart';
import '../data/orders_mock_data.dart';
import '../data/orders_models.dart';
import 'rate_order_navigation.dart';
import 'widgets/order_detail_widgets.dart';
import 'widgets/orders_shared_widgets.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _rateExpanded = true;
  bool _detailsExpanded = true;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  OrderDetail? _resolvedDetail() {
    final base = OrdersMockData.detailFor(widget.orderId);
    if (base == null) {
      return null;
    }

    final live = ref.watch(ordersProvider).activeOrders.where((order) {
      return order.id == widget.orderId;
    }).firstOrNull;

    if (live == null) {
      return base;
    }

    return base.copyWith(
      currentStage: live.currentStage,
      driver: live.driver,
      clearDriver: live.driver == null,
      etaMinutes: live.etaMinutes,
      clearEta: live.etaMinutes == null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = _resolvedDetail();

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: order == null
            ? Column(
                children: [
                  Padding(
                    padding: context.r.screenPadding.copyWith(
                      top: context.r.rh(8),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back),
                      ),
                    ),
                  ),
                  const Expanded(
                    child: OrdersEmptyState(message: 'Order not found'),
                  ),
                ],
              )
            : Column(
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
                    child: OrderDetailHeader(
                      order: order,
                      onBack: () => context.pop(),
                      onChat: () => openOrderChat(context, order.id),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.only(bottom: context.r.rh(28)),
                      children: [
                        VGapPx(8),
                        OrderStatusCard(order: order),
                        if (order.canRate) ...[
                          VGapPx(12),
                          OrderRateCard(
                            order: order,
                            expanded: _rateExpanded,
                            onToggle: () {
                              setState(() => _rateExpanded = !_rateExpanded);
                            },
                            onRate: () => openRateOrder(order.id),
                          ),
                        ],
                        if (order.driver != null &&
                            order.fulfillmentType ==
                                OrderFulfillmentType.partnerDelivery) ...[
                          VGapPx(12),
                          OrderDriverCard(driver: order.driver!),
                        ],
                        VGapPx(12),
                        OrderDetailsSection(
                          order: order,
                          expanded: _detailsExpanded,
                          onToggle: () {
                            setState(
                              () => _detailsExpanded = !_detailsExpanded,
                            );
                          },
                          onCallShop: () =>
                              _showMessage('Calling shop coming soon'),
                          onCopyShopId: () async {
                            await Clipboard.setData(
                              ClipboardData(text: order.nazdikwalaId),
                            );
                            if (!mounted) return;
                            _showMessage('Nazdikwala ID copied');
                          },
                          onReorder: () =>
                              _showMessage('${order.againLabel} coming soon'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
