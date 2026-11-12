import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/utils/phone_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../messages/presentation/messages_navigation.dart';
import '../../application/orders_provider.dart';
import '../../data/orders_formatters.dart';
import '../../data/orders_models.dart';
import 'orders_shared_widgets.dart';

class ActiveOrdersSliver extends StatelessWidget {
  const ActiveOrdersSliver({
    super.key,
    required this.orders,
    this.onHelp,
    this.onRate,
    this.onReorder,
    this.onOpen,
  });

  final List<ActiveOrder> orders;
  final ValueChanged<ActiveOrder>? onHelp;
  final ValueChanged<ActiveOrder>? onRate;
  final ValueChanged<ActiveOrder>? onReorder;
  final ValueChanged<ActiveOrder>? onOpen;

  @override
  Widget build(BuildContext context) {
    return SliverList.separated(
      itemCount: orders.length,
      separatorBuilder: (_, _) => VGapPx(14),
      itemBuilder: (context, index) {
        final order = orders[index];
        if (order.showDetailedTracking) {
          return ActiveOrderTrackingCard(
            order: order,
            onHelp: () => onHelp?.call(order),
            onRate: () => onRate?.call(order),
            onReorder: () => onReorder?.call(order),
            onOpen: () => onOpen?.call(order),
          );
        }
        return ActiveOrderSummaryCard(
          order: order,
          onHelp: () => onHelp?.call(order),
          onOpen: () => onOpen?.call(order),
        );
      },
    );
  }
}

class ActiveOrderTrackingCard extends ConsumerWidget {
  const ActiveOrderTrackingCard({
    super.key,
    required this.order,
    this.onHelp,
    this.onRate,
    this.onReorder,
    this.onOpen,
  });

  final ActiveOrder order;
  final VoidCallback? onHelp;
  final VoidCallback? onRate;
  final VoidCallback? onReorder;
  final VoidCallback? onOpen;

  bool get _delivered => order.currentStage == OrderStage.delivered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alreadyReviewed = ref.watch(
      ordersProvider.select((state) => state.isReviewed(order.id)),
    );
    return OrdersCardChrome(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrderStoreHeader(
            storeName: order.sellerName,
            locality: order.locality,
            totalAmount: order.totalAmount,
            imageColor: order.imageColor,
            placeholderIcon: order.placeholderIcon,
            imageUrl: order.imageUrl,
            savedAmount: order.savedAmount,
            dateLabel: OrdersFormatters.ordinalDate(order.placedAt),
            onTap: onOpen,
          ),
          if (order.items.isNotEmpty) ...[
            VGapPx(12),
            OrderLineItemsBox(items: order.items),
          ],
          VGapPx(16),
          OrderProgressTracker(
            currentStage: order.currentStage,
            activityType: order.activityType,
            needsPreparation: order.isFood,
          ),
          if (order.trackingImageUrl != null && !_delivered) ...[
            VGapPx(14),
            ClipRRect(
              borderRadius: BorderRadius.circular(context.r.rw(14)),
              child: cachedRemoteImage(
                context: context,
                url: order.trackingImageUrl!,
                width: double.infinity,
                height: context.r.rh(140),
                error: Container(
                  width: double.infinity,
                  height: context.r.rh(140),
                  color: AppColors.border,
                ),
              ),
            ),
          ],
          if (order.driver != null) ...[
            VGapPx(14),
            _DriverRow(driver: order.driver!, orderId: order.id),
          ],
          VGapPx(12),
          Divider(height: 1, color: AppColors.border.withValues(alpha: 0.85)),
          VGapPx(12),
          OrderFulfillmentStatusRow(
            activityType: order.activityType,
            statusMessage: _statusMessage(order),
          ),
          VGapPx(14),
          if (_delivered && alreadyReviewed)
            OrderCenteredAction(label: 'Order Again', onTap: onReorder ?? () {})
          else if (_delivered)
            OrderCardActions(
              leftLabel: 'Rate Order',
              rightLabel: 'Order Again',
              onLeft: onRate ?? () {},
              onRight: onReorder ?? () {},
            )
          else
            OrderCardActions(
              leftLabel: order.etaMinutes == null
                  ? 'Track Order'
                  : 'ETA ${order.etaMinutes} min',
              rightLabel: 'Need Help',
              onLeft: onOpen ?? () {},
              onRight: onHelp ?? () {},
            ),
        ],
      ),
    );
  }

  static String _statusMessage(ActiveOrder order) {
    if (order.statusLabel != null && order.statusLabel!.isNotEmpty) {
      return order.statusLabel!;
    }
    if (order.currentStage == OrderStage.delivered) {
      if (order.activityType == OrderActivityType.pickup) {
        return order.deliveredLabel ?? 'Picked up';
      }
      return order.deliveredLabel ?? 'Delivered';
    }
    return switch (order.currentStage) {
      OrderStage.initiated => 'Requested',
      OrderStage.confirmed => 'Confirmed',
      OrderStage.packing => 'Packing',
      OrderStage.outForDelivery => 'Out for delivery',
      OrderStage.delivered =>
        order.activityType == OrderActivityType.pickup
            ? 'Picked up'
            : 'Delivered',
    };
  }
}

class ActiveOrderSummaryCard extends StatelessWidget {
  const ActiveOrderSummaryCard({
    super.key,
    required this.order,
    this.onHelp,
    this.onOpen,
  });

  final ActiveOrder order;
  final VoidCallback? onHelp;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    return OrdersCardChrome(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrderStoreHeader(
            storeName: order.sellerName,
            locality: order.locality,
            totalAmount: order.totalAmount,
            imageColor: order.imageColor,
            placeholderIcon: order.placeholderIcon,
            imageUrl: order.imageUrl,
            savedAmount: order.savedAmount,
            dateLabel: OrdersFormatters.ordinalDate(order.placedAt),
            onTap: onOpen,
          ),
          if (order.items.isNotEmpty) ...[
            VGapPx(12),
            OrderLineItemsBox(items: order.items),
          ],
          VGapPx(12),
          Divider(height: 1, color: AppColors.border.withValues(alpha: 0.85)),
          VGapPx(12),
          OrderFulfillmentStatusRow(
            activityType: order.activityType,
            statusMessage: order.statusLabel ?? 'In progress',
          ),
          VGapPx(14),
          OrderCardActions(
            leftLabel: 'View Status',
            rightLabel: 'Need Help',
            onLeft: onOpen ?? () {},
            onRight: onHelp ?? () {},
          ),
        ],
      ),
    );
  }
}

class OrderProgressTracker extends StatelessWidget {
  const OrderProgressTracker({
    super.key,
    required this.currentStage,
    this.activityType = OrderActivityType.delivery,
    this.needsPreparation = true,
  });

  final OrderStage currentStage;
  final OrderActivityType activityType;
  final bool needsPreparation;

  List<CustomerFulfillmentStep> get _steps => customerFulfillmentSteps(
    activityType: activityType,
    needsPreparation: needsPreparation,
  );

  int get _currentIndex => customerFulfillmentIndex(_steps, currentStage);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final current = _currentIndex;
    final steps = _steps;
    final dotSize = r.rw(22);
    final connectorColor = AppColors.success.withValues(alpha: 0.35);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(steps.length, (index) {
        final isCompleted = index < current;
        final isCurrent = index == current;
        final showLeadingConnector = customerFulfillmentLeadingConnector(
          index,
          current,
        );
        final showTrailingConnector = customerFulfillmentTrailingConnector(
          index,
          current,
          steps.length,
        );

        return Expanded(
          child: Column(
            children: [
              SizedBox(
                height: dotSize,
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: showLeadingConnector
                            ? Container(height: 2, color: connectorColor)
                            : const SizedBox.shrink(),
                      ),
                    ),
                    _StageDot(isCompleted: isCompleted, isCurrent: isCurrent),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: showTrailingConnector
                            ? Container(height: 2, color: connectorColor)
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ),
              ),
              VGapPx(8),
              Text(
                steps[index].label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(9),
                  fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                  color: isCurrent
                      ? AppColors.homeNavActive
                      : AppColors.textMuted,
                  height: 1.2,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _StageDot extends StatelessWidget {
  const _StageDot({required this.isCompleted, required this.isCurrent});

  final bool isCompleted;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(22);

    if (isCompleted) {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: AppColors.success,
          shape: BoxShape.circle,
        ),
        child: Icon(LucideIcons.check, size: r.sp(12), color: Colors.white),
      );
    }

    if (isCurrent) {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: AppColors.homeNavActive,
          shape: BoxShape.circle,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.success, width: 2),
      ),
    );
  }
}

class _DriverRow extends StatelessWidget {
  const _DriverRow({required this.driver, required this.orderId});

  final OrderDriver driver;
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(40);

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(avatarSize / 2),
          child: driver.photoUrl != null
              ? cachedRemoteImage(
                  context: context,
                  url: driver.photoUrl!,
                  width: avatarSize,
                  height: avatarSize,
                  error: _avatarFallback(r, avatarSize),
                )
              : _avatarFallback(r, avatarSize),
        ),
        HGapPx(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                driver.name,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              VGapPx(2),
              Text(
                driver.vehicleInfo,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        _CircleActionButton(
          icon: LucideIcons.phone,
          color: AppColors.success,
          onTap: () => launchPhoneCall(
            driver.phone,
            onError: (message) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(message)));
            },
          ),
        ),
        HGapPx(8),
        _CircleActionButton(
          icon: LucideIcons.messageCircle,
          color: AppColors.homeNavActive,
          onTap: () => openOrderChat(context, orderId),
        ),
      ],
    );
  }

  Widget _avatarFallback(AppResponsive r, double size) {
    return Container(
      width: size,
      height: size,
      color: AppColors.border,
      child: Icon(LucideIcons.user, size: r.sp(18), color: AppColors.textMuted),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(40);

    return Material(
      color: color.withValues(alpha: 0.12),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: r.sp(16), color: color),
        ),
      ),
    );
  }
}
