import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../messages/presentation/messages_navigation.dart';
import '../../data/orders_list_helper.dart';
import '../../data/orders_models.dart';
import 'orders_shared_widgets.dart';
import 'past_orders_widgets.dart';

class AllOrdersList extends StatelessWidget {
  const AllOrdersList({
    super.key,
    required this.items,
    this.onReorder,
    this.onInvoice,
    this.onTrack,
    this.onRate,
  });

  final List<OrdersListItem> items;
  final ValueChanged<PastOrder>? onReorder;
  final ValueChanged<PastOrder>? onInvoice;
  final ValueChanged<ActiveOrder>? onTrack;
  final ValueChanged<PastOrder>? onRate;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(bottom: context.r.rh(24)),
      itemCount: items.length,
      separatorBuilder: (context, index) {
        final current = items[index];
        final next = index + 1 < items.length ? items[index + 1] : null;
        if (current is OrdersSectionHeaderItem ||
            next is OrdersSectionHeaderItem) {
          return VGapPx(10);
        }
        return VGapPx(12);
      },
      itemBuilder: (context, index) {
        final item = items[index];
        switch (item) {
          case OrdersSectionHeaderItem(:final title, :final subtitle):
            return OrdersSectionHeader(title: title, subtitle: subtitle);
          case OrdersEntryItem(:final entry):
            switch (entry) {
              case ActiveOrderEntry(:final order):
                if (order.showDetailedTracking &&
                    order.currentStage != OrderStage.delivered) {
                  return ActiveOrderTrackingCard(
                    order: order,
                    onTrack: () => onTrack?.call(order),
                  );
                }
                return ActiveOrderSummaryCard(
                  order: order,
                  onTrack: () => onTrack?.call(order),
                );
              case PastOrderEntry(:final order):
                return PastOrderCard(
                  order: order,
                  onReorder: () => onReorder?.call(order),
                  onInvoice: () => onInvoice?.call(order),
                  onRate: () => onRate?.call(order),
                );
            }
        }
      },
    );
  }
}

class ActiveOrderTrackingCard extends StatelessWidget {
  const ActiveOrderTrackingCard({
    super.key,
    required this.order,
    this.onTrack,
  });

  final ActiveOrder order;
  final VoidCallback? onTrack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(64);
    final statusLabel = activeOrderStatusLabel(order);
    final statusSubtitle = activeOrderStatusSubtitle(order);

    return OrderCardShell(
      statusBar: OrderStatusBar(
        label: statusLabel,
        subtitle: statusSubtitle,
        accentColor: AppColors.brandOrange,
        backgroundColor: AppColors.warningBg,
        leadingIcon: LucideIcons.truck,
        trailing: order.etaMinutes != null
            ? OrderStatusBadge(
                label: '${order.etaMinutes} min',
                color: AppColors.brandOrange,
                backgroundColor: Colors.white,
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeCardImage(
                width: imageSize,
                height: imageSize,
                imageColor: order.imageColor,
                placeholderIcon: order.placeholderIcon,
                imageUrl: order.imageUrl,
                borderRadius: BorderRadius.circular(r.radiusMd),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                    ),
                    VGapPx(6),
                    Text(
                      order.sellerName,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    VGapPx(2),
                    Text(
                      'Order #${order.orderNumber}',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          VGapPx(14),
          OrderProgressTracker(currentStage: order.currentStage),
          if (order.trackingImageUrl != null) ...[
            VGapPx(14),
            ClipRRect(
              borderRadius: BorderRadius.circular(r.radiusMd),
              child: Stack(
                children: [
                  Image.network(
                    order.trackingImageUrl!,
                    width: double.infinity,
                    height: r.rh(120),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: double.infinity,
                      height: r.rh(120),
                      color: AppColors.border,
                    ),
                  ),
                  Positioned(
                    left: r.rw(10),
                    bottom: r.rh(10),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.rw(8),
                        vertical: r.rh(4),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(r.radiusSm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.mapPin,
                            size: r.sp(12),
                            color: Colors.white,
                          ),
                          HGapPx(4),
                          Text(
                            'Live tracking',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(10),
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (order.driver != null) ...[
            VGapPx(14),
            OrderDriverSection(driver: order.driver!, orderId: order.id),
          ],
          VGapPx(14),
          Row(
            children: [
              OrderActionButton(
                label: 'Track order',
                icon: LucideIcons.mapPinned,
                primary: true,
                onTap: onTrack ?? () {},
              ),
              HGapPx(10),
              OrderActionButton(
                label: 'Help',
                icon: LucideIcons.headphones,
                onTap: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ActiveOrderSummaryCard extends StatelessWidget {
  const ActiveOrderSummaryCard({
    super.key,
    required this.order,
    this.onTrack,
  });

  final ActiveOrder order;
  final VoidCallback? onTrack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(64);
    final isDelivered = order.currentStage == OrderStage.delivered;
    final statusLabel = activeOrderStatusLabel(order);
    final accentColor =
        isDelivered ? AppColors.promoGreen : AppColors.homeNavActive;
    final backgroundColor =
        isDelivered ? AppColors.successBg : AppColors.searchChipBg;

    return OrderCardShell(
      statusBar: OrderStatusBar(
        label: statusLabel,
        subtitle: activeOrderStatusSubtitle(order),
        accentColor: accentColor,
        backgroundColor: backgroundColor,
        leadingIcon: isDelivered ? LucideIcons.circleCheck : LucideIcons.clock,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeCardImage(
                width: imageSize,
                height: imageSize,
                imageColor: order.imageColor,
                placeholderIcon: order.placeholderIcon,
                imageUrl: order.imageUrl,
                borderRadius: BorderRadius.circular(r.radiusMd),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                    ),
                    VGapPx(6),
                    Text(
                      order.sellerName,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    VGapPx(2),
                    Text(
                      'Order #${order.orderNumber}'
                      '${order.itemCount != null ? ' · ${order.itemCount} items' : ''}',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!isDelivered) ...[
            VGapPx(14),
            OrderProgressTracker(currentStage: order.currentStage, compact: true),
            VGapPx(14),
            Row(
              children: [
                OrderActionButton(
                  label: 'Track order',
                  icon: LucideIcons.mapPinned,
                  primary: true,
                  onTap: onTrack ?? () {},
                ),
                HGapPx(10),
                OrderActionButton(
                  label: 'Help',
                  icon: LucideIcons.headphones,
                  onTap: () {},
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class OrderProgressTracker extends StatelessWidget {
  const OrderProgressTracker({
    super.key,
    required this.currentStage,
    this.compact = false,
  });

  final OrderStage currentStage;
  final bool compact;

  static const _labels = [
    'Placed',
    'Confirmed',
    'Packed',
    'On the way',
    'Delivered',
  ];

  int get _currentIndex => OrderStage.values.indexOf(currentStage);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final current = _currentIndex;

    return Column(
      children: [
        SizedBox(
          height: r.rw(compact ? 20 : 24),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stepWidth = constraints.maxWidth / (_labels.length - 1);

              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Positioned(
                    left: stepWidth * 0.5,
                    right: stepWidth * 0.5,
                    top: r.rw(compact ? 9 : 11),
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.promoGreen.withValues(alpha: 0.5),
                            AppColors.border,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(_labels.length, (index) {
                      return _StageDot(
                        isCompleted: index < current,
                        isCurrent: index == current,
                        compact: compact,
                      );
                    }),
                  ),
                ],
              );
            },
          ),
        ),
        if (!compact) ...[
          VGapPx(8),
          Row(
            children: List.generate(_labels.length, (index) {
              final isCurrent = index == current;
              return Expanded(
                child: Text(
                  _labels[index],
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
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _StageDot extends StatelessWidget {
  const _StageDot({
    required this.isCompleted,
    required this.isCurrent,
    this.compact = false,
  });

  final bool isCompleted;
  final bool isCurrent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(compact ? 18 : 22);

    if (isCompleted) {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: AppColors.promoGreen,
          shape: BoxShape.circle,
        ),
        child: Icon(
          LucideIcons.check,
          size: r.sp(compact ? 10 : 12),
          color: Colors.white,
        ),
      );
    }

    if (isCurrent) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.homeNavActive,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.homeNavActive.withValues(alpha: 0.35),
              blurRadius: r.rw(6),
            ),
          ],
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border, width: 2),
      ),
    );
  }
}

class OrderDriverSection extends StatelessWidget {
  const OrderDriverSection({
    super.key,
    required this.driver,
    required this.orderId,
  });

  final OrderDriver driver;
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(40);

    return Container(
      padding: EdgeInsets.all(r.rw(10)),
      decoration: BoxDecoration(
        color: AppColors.homeBg,
        borderRadius: BorderRadius.circular(r.radiusMd),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(avatarSize / 2),
            child: driver.photoUrl != null
                ? Image.network(
                    driver.photoUrl!,
                    width: avatarSize,
                    height: avatarSize,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _avatarFallback(r, avatarSize),
                  )
                : _avatarFallback(r, avatarSize),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delivery partner',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(10),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                VGapPx(2),
                Text(
                  driver.name,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  driver.vehicleInfo,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          _CircleActionButton(
            icon: LucideIcons.phone,
            color: AppColors.promoGreen,
            onTap: () {},
          ),
          HGapPx(8),
          _CircleActionButton(
            icon: LucideIcons.messageCircle,
            color: AppColors.homeNavActive,
            onTap: () => openOrderChat(context, orderId),
          ),
        ],
      ),
    );
  }

  Widget _avatarFallback(AppResponsive r, double size) {
    return Container(
      width: size,
      height: size,
      color: AppColors.border,
      child: Icon(
        LucideIcons.user,
        size: r.sp(18),
        color: AppColors.textMuted,
      ),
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
    final size = r.rw(36);

    return Material(
      color: color.withValues(alpha: 0.12),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: r.sp(15), color: color),
        ),
      ),
    );
  }
}
