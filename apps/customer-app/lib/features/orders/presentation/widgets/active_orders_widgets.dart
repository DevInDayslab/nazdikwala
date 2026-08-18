import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../messages/presentation/messages_navigation.dart';
import '../../data/orders_models.dart';

class ActiveOrdersList extends StatelessWidget {
  const ActiveOrdersList({
    super.key,
    required this.orders,
  });

  final List<ActiveOrder> orders;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(bottom: context.r.rh(24)),
      itemCount: orders.length,
      separatorBuilder: (_, _) => VGapPx(12),
      itemBuilder: (context, index) {
        final order = orders[index];
        if (order.showDetailedTracking) {
          return ActiveOrderTrackingCard(order: order);
        }
        return ActiveOrderSummaryCard(order: order);
      },
    );
  }
}

class ActiveOrderTrackingCard extends StatelessWidget {
  const ActiveOrderTrackingCard({
    super.key,
    required this.order,
  });

  final ActiveOrder order;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(52);

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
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
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      'Order #${order.orderNumber} · ${order.sellerName}',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (order.etaMinutes != null)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(10),
                    vertical: r.rh(5),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningBg,
                    borderRadius: BorderRadius.circular(r.rw(999)),
                  ),
                  child: Text(
                    'ETA ${order.etaMinutes} min',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandOrange,
                    ),
                  ),
                ),
            ],
          ),
          VGapPx(16),
          OrderProgressTracker(currentStage: order.currentStage),
          if (order.trackingImageUrl != null) ...[
            VGapPx(14),
            ClipRRect(
              borderRadius: BorderRadius.circular(r.radiusMd),
              child: Image.network(
                order.trackingImageUrl!,
                width: double.infinity,
                height: r.rh(140),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: double.infinity,
                  height: r.rh(140),
                  color: AppColors.border,
                ),
              ),
            ),
          ],
          if (order.driver != null) ...[
            VGapPx(14),
            _DriverRow(driver: order.driver!, orderId: order.id),
          ],
        ],
      ),
    );
  }
}

class ActiveOrderSummaryCard extends StatelessWidget {
  const ActiveOrderSummaryCard({
    super.key,
    required this.order,
  });

  final ActiveOrder order;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(52);

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Row(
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
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(4),
                Text(
                  'Order #${order.orderNumber} · ${order.sellerName}',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (order.statusLabel != null)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(10),
                vertical: r.rh(5),
              ),
              decoration: BoxDecoration(
                color: AppColors.homeNavActive.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(r.rw(999)),
              ),
              child: Text(
                order.statusLabel!,
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeNavActive,
                ),
              ),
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
  });

  final OrderStage currentStage;

  static const _labels = [
    'Initiated',
    'Confirmed',
    'Packing',
    'Out for Delivery',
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
          height: r.rw(24),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stepWidth = constraints.maxWidth / (_labels.length - 1);

              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Positioned(
                    left: stepWidth * 0.5,
                    right: stepWidth * 0.5,
                    top: r.rw(11),
                    child: Container(
                      height: 2,
                      color: AppColors.success.withValues(alpha: 0.35),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(_labels.length, (index) {
                      final isCompleted = index < current;
                      final isCurrent = index == current;
                      return _StageDot(
                        isCompleted: isCompleted,
                        isCurrent: isCurrent,
                      );
                    }),
                  ),
                ],
              );
            },
          ),
        ),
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
    );
  }
}

class _StageDot extends StatelessWidget {
  const _StageDot({
    required this.isCompleted,
    required this.isCurrent,
  });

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
        child: Icon(
          LucideIcons.check,
          size: r.sp(12),
          color: Colors.white,
        ),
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
  const _DriverRow({
    required this.driver,
    required this.orderId,
  });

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
          onTap: () {},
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
