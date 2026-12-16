import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../cart/presentation/widgets/checkout_razorpay_pay_section.dart';
import '../../cart/presentation/widgets/direct_upi_payment_section.dart';
import '../../../core/config/app_config.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/routing/routes.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../../shops/presentation/shop_catalogue_navigation.dart';
import '../../cart/application/pending_place_order_provider.dart';
import '../application/orders_provider.dart';
import '../application/orders_repository_provider.dart';
import '../data/orders_models.dart';
import 'widgets/order_detail_widgets.dart';
import 'widgets/order_dispute_widgets.dart';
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
        await ref.read(ordersRepositoryProvider).cancelOrder(orderId: order.id);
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

  Widget _orderActionsSection(OrderDetail order) {
    final r = context.r;
    final canCancel = order.canCancelOrder;
    final showDispute =
        order.disputes.isEmpty &&
        (order.paymentStatus == OrderPaymentStatus.disputed ||
            order.paymentMode == OrderPaymentMode.directUpi);

    final actionLabelStyle = GoogleFonts.figtree(
      fontSize: r.sp(13),
      fontWeight: FontWeight.w700,
    );
    final outlinedStyle = OutlinedButton.styleFrom(
      foregroundColor: AppColors.homeNavActive,
      minimumSize: Size(0, r.rh(48)),
      padding: EdgeInsets.symmetric(horizontal: r.rw(8)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.radiusLg),
      ),
    );
    final cancelStyle = OutlinedButton.styleFrom(
      foregroundColor: AppColors.error,
      backgroundColor: AppColors.surface,
      side: const BorderSide(color: AppColors.border),
      minimumSize: Size(0, r.rh(48)),
      padding: EdgeInsets.symmetric(horizontal: r.rw(8)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.radiusLg),
      ),
    );

    Future<void> openDispute() async {
      final reason = await showOpenDisputeSheet(context);
      if (reason == null || !mounted) return;
      try {
        await ref
            .read(ordersRepositoryProvider)
            .createDispute(orderId: order.id, reason: reason);
        if (!mounted) return;
        ref.invalidate(orderDetailProvider(widget.orderId));
        _showMessage('Dispute submitted');
      } on Object catch (error) {
        _showMessage(error.toString());
      }
    }

    Widget disputeButton() {
      return OutlinedButton.icon(
        key: const Key('order-open-dispute-button'),
        style: outlinedStyle,
        onPressed: openDispute,
        icon: Icon(LucideIcons.triangleAlert, size: r.sp(16)),
        label: Text(
          'Open dispute',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: actionLabelStyle,
        ),
      );
    }

    Widget cancelButton() {
      return OutlinedButton.icon(
        key: const Key('order-cancel-button'),
        style: cancelStyle,
        onPressed: canCancel && !_cancelling ? () => _cancelOrder(order) : null,
        icon: _cancelling
            ? SizedBox(
                height: r.sp(16),
                width: r.sp(16),
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.error,
                ),
              )
            : Icon(LucideIcons.circleX, size: r.sp(16)),
        label: Text(
          _cancelling ? 'Cancelling...' : 'Cancel order',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: actionLabelStyle,
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (order.disputes.isNotEmpty) ...[
            OrderDisputeCard(dispute: order.disputes.first),
            SizedBox(height: r.rh(10)),
          ],
          Row(
            children: [
              if (showDispute) Expanded(child: disputeButton()),
              if (showDispute) HGapPx(10),
              Expanded(child: cancelButton()),
            ],
          ),
          if (!canCancel) ...[
            SizedBox(height: r.rh(6)),
            Text(
              order.cancelBlockedReason,
              key: const Key('order-cancel-blocked-reason'),
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: r.sp(12),
              ),
            ),
          ],
          SizedBox(height: r.rh(10)),
          OrderGhostButton(
            key: const Key('order-help-button'),
            label: 'Need Help',
            onTap: () => context.push(AppRoutes.profileHelp),
          ),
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
    final placeFailure = ref
        .watch(pendingPlaceOrderProvider)
        .failureFor(widget.orderId);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.tile,
        body: SafeArea(
          bottom: false,
          child: detailAsync.when(
            skipLoadingOnReload: true,
            loading: () => Column(
              children: [
                Padding(
                  padding: context.r.headerPadding(),
                  child: const Align(
                    alignment: Alignment.centerLeft,
                    child: AppBackButton(),
                  ),
                ),
                const Expanded(child: SkeletonListBody()),
              ],
            ),
            error: (error, _) => Column(
              children: [
                Padding(
                  padding: context.r.headerPadding(),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: const AppBackButton(),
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
                        child: const AppBackButton(),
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
                    onBack: () => popOrGoHome(context),
                    onChat: () => openOrderChat(
                      context,
                      order.id,
                      vendorId: order.shopId,
                    ),
                  ),
                  if (placeFailure != null) ...[
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        context.r.rw(16),
                        8,
                        context.r.rw(16),
                        0,
                      ),
                      child: Material(
                        color: AppColors.errorBg,
                        borderRadius: BorderRadius.circular(context.r.radiusMd),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            placeFailure,
                            style: TextStyle(
                              color: AppColors.error,
                              fontSize: context.r.sp(13),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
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
                            order.paymentMode == OrderPaymentMode.directUpi &&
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
                              ref.invalidate(
                                orderDetailProvider(widget.orderId),
                              );
                              ref.read(ordersProvider.notifier).refresh();
                            },
                          ),
                          VGapPx(12),
                        ],
                        if (AppConfig.useApi && order.canPayRazorpay) ...[
                          CheckoutRazorpayPaySection(
                            orderId: order.id,
                            showSectionTitle: false,
                            onPaid: () {
                              ref.invalidate(
                                orderDetailProvider(widget.orderId),
                              );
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          VGapPx(12),
                        ],
                        OrderDetailsSection(
                          order: order,
                          expanded: _detailsExpanded,
                          onToggle: () {
                            setState(
                              () => _detailsExpanded = !_detailsExpanded,
                            );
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
                            _showMessage('Gloxal ID copied');
                          },
                          onReorder: () {
                            if (order.shopId.isEmpty) {
                              _showMessage('Shop is no longer available');
                              return;
                            }
                            openShopCatalogue(context, order.shopId);
                          },
                        ),
                        VGapPx(12),
                        _orderActionsSection(order),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
