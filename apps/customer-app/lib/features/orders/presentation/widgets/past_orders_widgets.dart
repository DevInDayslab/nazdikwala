import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/orders_formatters.dart';
import '../../data/orders_models.dart';
import 'orders_shared_widgets.dart';

class PastOrderCard extends StatelessWidget {
  const PastOrderCard({
    super.key,
    required this.order,
    required this.onReorder,
    required this.onInvoice,
    this.onRate,
  });

  final PastOrder order;
  final VoidCallback onReorder;
  final VoidCallback onInvoice;
  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(64);
    final isCancelled = order.status == PastOrderStatus.cancelled;
    final itemLabel = order.isBooking
        ? '${order.itemCount} booking'
        : '${order.itemCount} ${order.itemCount == 1 ? 'item' : 'items'}';
    final statusLabel = isCancelled ? 'Cancelled' : 'Delivered';
    final accentColor = isCancelled ? AppColors.error : AppColors.promoGreen;
    final backgroundColor = isCancelled ? AppColors.errorBg : AppColors.successBg;

    return OrderCardShell(
      statusBar: OrderStatusBar(
        label: statusLabel,
        subtitle:
            '${OrdersFormatters.orderDate(order.date)} · $itemLabel · ${OrdersFormatters.inr(order.totalAmount)}',
        accentColor: accentColor,
        backgroundColor: backgroundColor,
        leadingIcon: isCancelled ? LucideIcons.circleX : LucideIcons.circleCheck,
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
                      order.storeName,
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
                      itemLabel,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    VGapPx(2),
                    Text(
                      OrdersFormatters.inr(order.totalAmount),
                      style: GoogleFonts.inter(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: r.sp(18),
                color: AppColors.textMuted,
              ),
            ],
          ),
          if (order.rating != null) ...[
            VGapPx(12),
            _StarRating(rating: order.rating!),
          ],
          VGapPx(14),
          Row(
            children: [
              OrderActionButton(
                label: order.isBooking ? 'Book again' : 'Buy again',
                icon: LucideIcons.rotateCcw,
                primary: !isCancelled,
                onTap: onReorder,
              ),
              HGapPx(10),
              OrderActionButton(
                label: 'Invoice',
                icon: LucideIcons.download,
                onTap: onInvoice,
              ),
            ],
          ),
          if (!isCancelled && order.rating == null) ...[
            VGapPx(10),
            OrderActionButton(
              label: 'Rate this order',
              icon: LucideIcons.star,
              expanded: false,
              onTap: onRate ?? onReorder,
            ),
          ],
        ],
      ),
    );
  }
}

class _StarRating extends StatelessWidget {
  const _StarRating({required this.rating});

  final int rating;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Text(
          'Your rating',
          style: GoogleFonts.inter(
            fontSize: r.sp(11),
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        HGapPx(8),
        ...List.generate(5, (index) {
          final filled = index < rating;
          return Padding(
            padding: EdgeInsets.only(right: r.rw(2)),
            child: Icon(
              filled ? Icons.star_rounded : Icons.star_outline_rounded,
              size: r.sp(16),
              color: filled ? const Color(0xFFF59E0B) : AppColors.border,
            ),
          );
        }),
      ],
    );
  }
}
