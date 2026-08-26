import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/utils/phone_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../messages/presentation/messages_navigation.dart';
import '../../data/orders_list_helper.dart';
import '../../data/orders_models.dart';

class OrderTrackHeader extends StatelessWidget {
  const OrderTrackHeader({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.headerPadding(bottom: 4),
      child: Row(
        children: [
          AppBackButton(onPressed: onBack),
          SizedBox(width: r.headerBackGap),
          Text(
            'Track Order',
            style: GoogleFonts.inter(
              fontSize: r.sp(20),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class OrderTrackSummaryCard extends StatelessWidget {
  const OrderTrackSummaryCard({super.key, required this.order});

  final ActiveOrder order;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(72);

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: r.rw(10),
            offset: Offset(0, r.rh(3)),
          ),
        ],
      ),
      child: Row(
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
                    fontSize: r.sp(15),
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
                VGapPx(4),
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
    );
  }
}

class OrderTrackStatusBanner extends StatelessWidget {
  const OrderTrackStatusBanner({super.key, required this.order});

  final ActiveOrder order;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isDelivered = order.currentStage == OrderStage.delivered;
    final accentColor =
        isDelivered ? AppColors.promoGreen : AppColors.brandOrange;
    final backgroundColor =
        isDelivered ? AppColors.successBg : AppColors.warningBg;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: accentColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: r.rw(40),
            height: r.rw(40),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isDelivered ? LucideIcons.circleCheck : LucideIcons.truck,
              size: r.sp(20),
              color: accentColor,
            ),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activeOrderStatusLabel(order),
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                VGapPx(2),
                Text(
                  activeOrderStatusSubtitle(order),
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (order.etaMinutes != null && !isDelivered)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(10),
                vertical: r.rh(6),
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(r.rw(999)),
              ),
              child: Text(
                '${order.etaMinutes} min',
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class OrderTrackTimeline extends StatelessWidget {
  const OrderTrackTimeline({super.key, required this.currentStage});

  final OrderStage currentStage;

  static const _stages = [
    (
      stage: OrderStage.initiated,
      title: 'Order placed',
      subtitle: 'We received your order',
      icon: LucideIcons.shoppingBag,
    ),
    (
      stage: OrderStage.confirmed,
      title: 'Confirmed',
      subtitle: 'Seller accepted the order',
      icon: LucideIcons.circleCheck,
    ),
    (
      stage: OrderStage.packing,
      title: 'Packed',
      subtitle: 'Items are ready for pickup',
      icon: LucideIcons.package,
    ),
    (
      stage: OrderStage.outForDelivery,
      title: 'Out for delivery',
      subtitle: 'Delivery partner is on the way',
      icon: LucideIcons.truck,
    ),
    (
      stage: OrderStage.delivered,
      title: 'Delivered',
      subtitle: 'Order delivered successfully',
      icon: LucideIcons.house,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final currentIndex = OrderStage.values.indexOf(currentStage);

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order updates',
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(14),
          ...List.generate(_stages.length, (index) {
            final item = _stages[index];
            final isCompleted = index < currentIndex;
            final isCurrent = index == currentIndex;
            final isLast = index == _stages.length - 1;

            return _TimelineRow(
              title: item.title,
              subtitle: item.subtitle,
              icon: item.icon,
              isCompleted: isCompleted,
              isCurrent: isCurrent,
              isLast: isLast,
            );
          }),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isCompleted,
    required this.isCurrent,
    required this.isLast,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool isCompleted;
  final bool isCurrent;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final dotColor = isCompleted || isCurrent
        ? AppColors.promoGreen
        : AppColors.border;
    final titleColor = isCurrent || isCompleted
        ? AppColors.textPrimary
        : AppColors.textMuted;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: r.rw(28),
            child: Column(
              children: [
                Container(
                  width: r.rw(24),
                  height: r.rw(24),
                  decoration: BoxDecoration(
                    color: isCompleted || isCurrent
                        ? dotColor
                        : AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: dotColor,
                      width: isCompleted || isCurrent ? 0 : 2,
                    ),
                  ),
                  child: Icon(
                    isCompleted ? LucideIcons.check : icon,
                    size: r.sp(12),
                    color: isCompleted || isCurrent
                        ? Colors.white
                        : AppColors.textMuted,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: EdgeInsets.symmetric(vertical: r.rh(4)),
                      color: isCompleted
                          ? AppColors.promoGreen.withValues(alpha: 0.5)
                          : AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          HGapPx(10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : r.rh(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight:
                          isCurrent ? FontWeight.w800 : FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OrderTrackMapPreview extends StatelessWidget {
  const OrderTrackMapPreview({
    super.key,
    required this.imageUrl,
  });

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: r.rw(10),
            offset: Offset(0, r.rh(3)),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Image.network(
            imageUrl,
            width: double.infinity,
            height: r.rh(180),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: double.infinity,
              height: r.rh(180),
              color: AppColors.border,
              child: Icon(
                LucideIcons.map,
                size: r.sp(32),
                color: AppColors.textMuted,
              ),
            ),
          ),
          Positioned(
            left: r.rw(12),
            top: r.rh(12),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(10),
                vertical: r.rh(5),
              ),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(r.rw(999)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: r.rw(8),
                    height: r.rw(8),
                    decoration: const BoxDecoration(
                      color: AppColors.promoGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  HGapPx(6),
                  Text(
                    'Live location',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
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
          _TrackCircleActionButton(
            icon: LucideIcons.phone,
            color: AppColors.promoGreen,
            onTap: () => launchPhoneCall(
              driver.phone,
              onError: (message) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(message)),
                );
              },
            ),
          ),
          HGapPx(8),
          _TrackCircleActionButton(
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
      child: Icon(LucideIcons.user, size: r.sp(18), color: AppColors.textMuted),
    );
  }
}

class _TrackCircleActionButton extends StatelessWidget {
  const _TrackCircleActionButton({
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
