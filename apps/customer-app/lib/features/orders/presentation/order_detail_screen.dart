import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../cart/application/checkout_order_repository_provider.dart';
import '../../cart/data/checkout_razorpay_payment.dart';
import '../../cart/presentation/widgets/direct_upi_payment_section.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../../shops/presentation/shop_catalogue_navigation.dart';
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
  bool _cancelling = false;
  bool _paying = false;
  String? _paymentFingerprint;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _cancelOrder(OrderDetail order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Cancel this order?'),
          content: const Text(
            'The shop will be notified and this request will be closed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep order'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Cancel order'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cancelling = true);
    try {
      if (AppConfig.useApi) {
        await ref.read(ordersRepositoryProvider).cancelOrder(
          orderId: order.id,
        );
        ref.invalidate(orderDetailProvider(widget.orderId));
        await ref.read(ordersProvider.notifier).refresh();
      }
      if (!mounted) return;
      _showMessage('Order cancelled');
    } on Object catch (error) {
      if (!mounted) return;
      _showMessage(error.toString());
    } finally {
      if (mounted) {
        setState(() => _cancelling = false);
      }
    }
  }

  Future<void> _payRazorpay(OrderDetail order) async {
    if (_paying) return;
    setState(() => _paying = true);
    try {
      await collectRazorpayForOrder(
        repository: ref.read(checkoutOrderRepositoryProvider),
        orderId: order.id,
      );
      ref.invalidate(orderDetailProvider(widget.orderId));
      await ref.read(ordersProvider.notifier).refresh();
      if (!mounted) return;
      _showMessage('Payment captured');
    } on StateError catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } on Object catch (error) {
      if (!mounted) return;
      _showMessage(error.toString());
    } finally {
      if (mounted) {
        setState(() => _paying = false);
      }
    }
  }

  Widget _cancelSection(OrderDetail order) {
    final canCancel = order.canCancelOrder;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.r.rw(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton(
            key: const Key('order-cancel-button'),
            onPressed: canCancel && !_cancelling
                ? () => _cancelOrder(order)
                : null,
            child: _cancelling
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Cancel order'),
          ),
          if (!canCancel) ...[
            SizedBox(height: context.r.rh(6)),
            Text(
              order.cancelBlockedReason,
              key: const Key('order-cancel-blocked-reason'),
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: context.r.sp(12),
              ),
            ),
          ],
        ],
      ),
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
                      if (AppConfig.useApi && order.canPayRazorpay) ...[
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.r.rw(16),
                          ),
                          child: FilledButton(
                            key: const Key('order-pay-now-button'),
                            onPressed: _paying
                                ? null
                                : () => _payRazorpay(order),
                            child: Text(
                              _paying ? 'Opening Razorpay…' : 'Pay now',
                            ),
                          ),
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
                      _cancelSection(order),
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
                        onReorder: () {
                          if (order.shopId.isEmpty) {
                            _showMessage('Shop is no longer available');
                            return;
                          }
                          openShopCatalogue(context, order.shopId);
                        },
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
