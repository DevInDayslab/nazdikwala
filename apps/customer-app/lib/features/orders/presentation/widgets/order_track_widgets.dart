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
            style: GoogleFonts.figtree(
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
  const OrderTrackSummaryCard({super.key, required this.order, this.onTap});

  final ActiveOrder order;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(56);

    final card = Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusXl),
        border: Border.all(color: AppColors.navySoft),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: r.rw(14),
            offset: Offset(0, r.rh(4)),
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
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.3,
                  ),
                ),
                VGapPx(6),
                Text(
                  order.sellerName,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                VGapPx(4),
                Text(
                  'Order #${order.orderNumber}',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null)
            Padding(
              padding: EdgeInsets.only(left: r.rw(8), top: r.rh(18)),
              child: Icon(
                LucideIcons.chevronRight,
                size: r.sp(18),
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
    );

    if (onTap == null) return card;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: card,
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
    final eta = order.etaMinutes;
    final showEta = eta != null && !isDelivered;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(18)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, Color(0xFF1E2A78)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(r.radiusXl),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.22),
            blurRadius: r.rw(18),
            offset: Offset(0, r.rh(6)),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  showEta ? 'Estimated arrival' : activeOrderStatusLabel(order),
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
                VGapPx(4),
                Text(
                  showEta ? '$eta min' : activeOrderStatusSubtitle(order),
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(showEta ? 26 : 15),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                if (showEta) ...[
                  VGapPx(4),
                  Text(
                    activeOrderStatusLabel(order),
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w600,
                      color: AppColors.brandOrange,
                    ),
                  ),
                ],
              ],
            ),
          ),
          HGapPx(12),
          Container(
            width: r.rw(52),
            height: r.rw(52),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isDelivered ? LucideIcons.circleCheck : LucideIcons.truck,
              size: r.sp(24),
              color: isDelivered ? AppColors.promoGreen : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class OrderTrackTimeline extends StatelessWidget {
  const OrderTrackTimeline({
    super.key,
    required this.currentStage,
    this.activityType = OrderActivityType.delivery,
    this.needsPreparation = true,
  });

  final OrderStage currentStage;
  final OrderActivityType activityType;
  final bool needsPreparation;

  static IconData _iconFor(OrderStage stage) {
    return switch (stage) {
      OrderStage.initiated => LucideIcons.shoppingBag,
      OrderStage.confirmed => LucideIcons.circleCheck,
      OrderStage.packing => LucideIcons.package,
      OrderStage.outForDelivery => LucideIcons.truck,
      OrderStage.delivered => LucideIcons.house,
    };
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final stages = customerFulfillmentSteps(
      activityType: activityType,
      needsPreparation: needsPreparation,
    );
    final currentIndex = customerFulfillmentIndex(stages, currentStage);

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusXl),
        border: Border.all(color: AppColors.navySoft),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: r.rw(14),
            offset: Offset(0, r.rh(4)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order updates',
            style: GoogleFonts.figtree(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(14),
          ...List.generate(stages.length, (index) {
            final item = stages[index];
            final isCompleted = index < currentIndex;
            final isCurrent = index == currentIndex;
            final isLast = index == stages.length - 1;

            return _TimelineRow(
              title: item.displayTitle,
              subtitle: item.subtitle,
              icon: _iconFor(item.stage),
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
    final dotColor = isCompleted
        ? AppColors.promoGreen
        : isCurrent
        ? AppColors.navy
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
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(13),
                      fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    subtitle,
                    style: GoogleFonts.figtree(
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
  const OrderTrackMapPreview({super.key, required this.imageUrl});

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
          cachedRemoteImage(
            context: context,
            url: imageUrl,
            width: double.infinity,
            height: r.rh(180),
            error: Container(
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
                    style: GoogleFonts.figtree(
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
                  'Delivery partner',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(10),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                VGapPx(2),
                Text(
                  driver.name,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  driver.vehicleInfo,
                  style: GoogleFonts.figtree(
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
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(message)));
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
