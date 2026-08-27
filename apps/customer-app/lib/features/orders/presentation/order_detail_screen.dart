import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../cart/presentation/widgets/direct_upi_payment_section.dart';
import '../../../core/config/app_config.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../application/orders_provider.dart';
import '../application/orders_repository_provider.dart';
import '../data/orders_models.dart';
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
  String? _paymentFingerprint;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  OrderDetail? _mergeLiveState(OrderDetail detail) {
    final ordersState = ref.watch(ordersProvider);
    final live = ordersState.activeOrderById(widget.orderId);
    final review = ordersState.reviewFor(widget.orderId);
    var merged = detail;

    if (live != null) {
      merged = merged.copyWith(
        currentStage: live.currentStage,
        driver: live.driver,
        clearDriver: live.driver == null,
        etaMinutes: live.etaMinutes,
        clearEta: live.etaMinutes == null,
      );
    }

    if (review != null) {
      merged = merged.copyWith(rating: review.rating);
    }

    return merged;
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(orderDetailProvider(widget.orderId));

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: detailAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Column(
            children: [
              Padding(
                padding: context.r.headerPadding(),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AppBackButton(onPressed: () => context.pop()),
                ),
              ),
              Expanded(child: Center(child: Text(error.toString()))),
            ],
          ),
          data: (base) {
            if (base == null) {
              return Column(
                children: [
                  Padding(
                    padding: context.r.headerPadding(),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AppBackButton(onPressed: () => context.pop()),
                    ),
                  ),
                  const Expanded(
                    child: OrdersEmptyState(message: 'Order not found'),
                  ),
                ],
              );
            }

            final order = _mergeLiveState(base)!;

            return Column(
              children: [
                OrderDetailHeader(
                  order: order,
                  onBack: () => context.pop(),
                  onChat: () => openOrderChat(
                    context,
                    order.id,
                    vendorId: order.shopId,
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
                        ),
                      ],
                      if (order.driver != null &&
                          order.fulfillmentType ==
                              OrderFulfillmentType.partnerDelivery) ...[
                        VGapPx(12),
                        OrderDriverCard(driver: order.driver!),
                      ],
                      VGapPx(12),
                      if (AppConfig.useApi &&
                          (order.canPayDirectUpi ||
                              order.isPaymentVerificationPending ||
                              order.rawOrderStatus ==
                                  'PENDING_VENDOR_ACCEPTANCE')) ...[
                        DirectUpiPaymentSection(
                          orderId: order.id,
                          sellerId: order.shopId,
                          onOrderUpdated: (updated) {
                            final fingerprint =
                                '${updated.orderStatus}|${updated.paymentStatus}';
                            if (_paymentFingerprint == fingerprint) return;
                            _paymentFingerprint = fingerprint;
                            ref.invalidate(orderDetailProvider(widget.orderId));
                            ref.read(ordersProvider.notifier).refresh();
                          },
                        ),
                        VGapPx(12),
                      ],
                      if (order.refunds.isNotEmpty) ...[
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.r.rw(16),
                          ),
                          child: Text(
                            'Refund: ${order.refunds.first.status}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        VGapPx(12),
                      ],
                      if (order.disputes.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.r.rw(16),
                          ),
                          child: Text(
                            'Dispute: ${order.disputes.first.status}',
                          ),
                        )
                      else if (order.paymentStatus ==
                              OrderPaymentStatus.disputed ||
                          order.paymentMode == OrderPaymentMode.directUpi)
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.r.rw(16),
                          ),
                          child: OutlinedButton(
                            onPressed: () async {
                              try {
                                await ref
                                    .read(ordersRepositoryProvider)
                                    .createDispute(
                                      orderId: order.id,
                                      reason: 'Payment or order issue',
                                    );
                                ref.invalidate(
                                  orderDetailProvider(widget.orderId),
                                );
                              } on Object catch (error) {
                                _showMessage(error.toString());
                              }
                            },
                            child: const Text('Open dispute'),
                          ),
                        ),
                      VGapPx(12),
                      OrderDetailsSection(
                        order: order,
                        expanded: _detailsExpanded,
                        onToggle: () {
                          setState(() => _detailsExpanded = !_detailsExpanded);
                        },
                        onCallShop: () => launchPhoneCall(
                          order.shopPhone,
                          onError: _showMessage,
                        ),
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
            );
          },
        ),
      ),
    );
  }
}
