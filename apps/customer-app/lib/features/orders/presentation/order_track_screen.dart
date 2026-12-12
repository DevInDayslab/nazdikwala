import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/routing/app_back.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/orders_provider.dart';
import '../data/orders_models.dart';
import 'order_detail_navigation.dart';
import 'widgets/order_track_widgets.dart';

class OrderTrackScreen extends ConsumerWidget {
  const OrderTrackScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersState = ref.watch(ordersProvider);
    final order = ordersState.activeOrderById(orderId);

    if (order == null) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              OrderTrackHeader(onBack: () => popOrGoHome(context)),
              const Expanded(child: Center(child: Text('Order not found'))),
            ],
          ),
        ),
      );
    }

    final isDelivered = order.currentStage == OrderStage.delivered;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            OrderTrackHeader(onBack: () => popOrGoHome(context)),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(bottom: context.r.rh(24)),
                children: [
                  VGapPx(8),
                  OrderTrackStatusBanner(order: order),
                  VGapPx(12),
                  OrderTrackTimeline(
                    currentStage: order.currentStage,
                    activityType: order.activityType,
                    needsPreparation: order.isFood,
                  ),
                  if (order.driver != null && !isDelivered) ...[
                    VGapPx(12),
                    Padding(
                      padding: context.r.screenPadding.copyWith(
                        top: 0,
                        bottom: 0,
                      ),
                      child: OrderDriverSection(
                        driver: order.driver!,
                        orderId: order.id,
                      ),
                    ),
                  ],
                  VGapPx(16),
                  Padding(
                    padding: context.r.screenPadding.copyWith(
                      top: 0,
                      bottom: context.r.rh(8),
                    ),
                    child: Text(
                      'Order details',
                      style: TextStyle(
                        fontSize: context.r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  OrderTrackSummaryCard(
                    order: order,
                    onTap: () => openOrderDetail(order.id),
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
