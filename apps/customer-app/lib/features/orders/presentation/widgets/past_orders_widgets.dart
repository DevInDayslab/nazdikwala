import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../application/orders_provider.dart';
import '../../data/orders_formatters.dart';
import '../../data/orders_models.dart';
import 'orders_shared_widgets.dart';

class PastOrdersList extends StatelessWidget {
  const PastOrdersList({
    super.key,
    required this.orders,
    this.onReorder,
    this.onRate,
    this.onOpen,
  });

  final List<PastOrder> orders;
  final ValueChanged<PastOrder>? onReorder;
  final ValueChanged<PastOrder>? onRate;
  final ValueChanged<PastOrder>? onOpen;

  @override
  Widget build(BuildContext context) {
    return SliverList.separated(
      itemCount: orders.length,
      separatorBuilder: (_, _) => VGapPx(14),
      itemBuilder: (context, index) {
        final order = orders[index];
        return PastOrderCard(
          order: order,
          onReorder: () => onReorder?.call(order),
          onRate: () => onRate?.call(order),
          onOpen: () => onOpen?.call(order),
        );
      },
    );
  }
}

class PastOrderCard extends ConsumerWidget {
  const PastOrderCard({
    super.key,
    required this.order,
    required this.onReorder,
    required this.onRate,
    required this.onOpen,
  });

  final PastOrder order;
  final VoidCallback onReorder;
  final VoidCallback onRate;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alreadyReviewed = ref.watch(
      ordersProvider.select((state) => state.isReviewed(order.id)),
    );
    final showRate = order.canShowRate && !alreadyReviewed;

    return OrdersCardChrome(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrderStoreHeader(
            storeName: order.storeName,
            detail: orderDetailLine(order.itemCount, order.activityType),
            totalAmount: order.totalAmount,
            imageColor: order.imageColor,
            placeholderIcon: order.placeholderIcon,
            imageUrl: order.imageUrl,
            savedAmount: order.savedAmount,
            dateLabel: OrdersFormatters.ordinalDate(order.date),
            onTap: onOpen,
          ),
          if (order.items.isNotEmpty) ...[
            VGapPx(12),
            OrderLineItemsBox(items: order.items),
          ],
          VGapPx(12),
          Divider(height: 1, color: AppColors.border.withValues(alpha: 0.85)),
          VGapPx(12),
          Row(
            children: [
              Icon(
                order.isCancelled
                    ? LucideIcons.circleX
                    : LucideIcons.circleCheck,
                size: context.r.sp(16),
                color: order.isCancelled ? AppColors.error : AppColors.success,
              ),
              HGapPx(6),
              Expanded(
                child: Text(
                  order.resolvedStatusMessage,
                  style: GoogleFonts.figtree(
                    fontSize: context.r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (!showRate)
                SizedBox(
                  width: context.r.rw(116),
                  child: OrderGhostButton(
                    label: order.againLabel,
                    onTap: onReorder,
                    emphasized: true,
                  ),
                ),
            ],
          ),
          if (showRate) ...[
            VGapPx(12),
            OrderCardActions(
              leftLabel: order.rateLabel,
              rightLabel: order.againLabel,
              onLeft: onRate,
              onRight: onReorder,
            ),
          ],
        ],
      ),
    );
  }
}
