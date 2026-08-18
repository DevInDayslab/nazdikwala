import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/orders_formatters.dart';
import '../../data/orders_models.dart';

class PastOrdersStatsCard extends StatelessWidget {
  const PastOrdersStatsCard({
    super.key,
    required this.stats,
  });

  final PastOrdersStats stats;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.symmetric(vertical: r.rh(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatItem(
              value: '${stats.totalOrders}',
              label: 'Orders',
            ),
          ),
          Container(
            width: 1,
            height: r.rh(36),
            color: AppColors.border,
          ),
          Expanded(
            child: _StatItem(
              value: OrdersFormatters.inr(stats.totalSpent),
              label: 'Total Spent',
            ),
          ),
          Container(
            width: 1,
            height: r.rh(36),
            color: AppColors.border,
          ),
          Expanded(
            child: _StatItem(
              value: OrdersFormatters.inr(stats.totalSaved),
              label: 'Saved',
              valueColor: AppColors.promoGreen,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.value,
    required this.label,
    this.valueColor,
  });

  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: r.sp(16),
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
        VGapPx(4),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(11),
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class PastOrdersFilterChips extends StatelessWidget {
  const PastOrdersFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final PastOrderFilter selected;
  final ValueChanged<PastOrderFilter> onSelected;

  static const _labels = {
    PastOrderFilter.all: 'All',
    PastOrderFilter.thisMonth: 'This Month',
    PastOrderFilter.delivered: 'Delivered',
    PastOrderFilter.cancelled: 'Cancelled',
  };

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: PastOrderFilter.values.map((filter) {
          final isSelected = filter == selected;
          return Padding(
            padding: EdgeInsets.only(right: r.rw(8)),
            child: FilterChip(
              label: Text(_labels[filter]!),
              selected: isSelected,
              onSelected: (_) => onSelected(filter),
              showCheckmark: false,
              labelStyle: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
              backgroundColor: AppColors.surface,
              selectedColor: AppColors.homeNavActive,
              side: BorderSide(
                color: isSelected
                    ? AppColors.homeNavActive
                    : AppColors.border.withValues(alpha: 0.9),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(r.rw(999)),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(4),
                vertical: r.rh(2),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class PastOrdersList extends StatelessWidget {
  const PastOrdersList({
    super.key,
    required this.orders,
    this.onReorder,
    this.onInvoice,
  });

  final List<PastOrder> orders;
  final ValueChanged<PastOrder>? onReorder;
  final ValueChanged<PastOrder>? onInvoice;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(bottom: context.r.rh(24)),
      itemCount: orders.length,
      separatorBuilder: (_, _) => VGapPx(12),
      itemBuilder: (context, index) {
        final order = orders[index];
        return PastOrderCard(
          order: order,
          onReorder: () => onReorder?.call(order),
          onInvoice: () => onInvoice?.call(order),
        );
      },
    );
  }
}

class PastOrderCard extends StatelessWidget {
  const PastOrderCard({
    super.key,
    required this.order,
    required this.onReorder,
    required this.onInvoice,
  });

  final PastOrder order;
  final VoidCallback onReorder;
  final VoidCallback onInvoice;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(52);
    final itemLabel = order.isBooking
        ? '${order.itemCount} booking'
        : '${order.itemCount} ${order.itemCount == 1 ? 'item' : 'items'}';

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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.storeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(14),
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (order.status == PastOrderStatus.cancelled)
                          Container(
                            margin: EdgeInsets.only(left: r.rw(8)),
                            padding: EdgeInsets.symmetric(
                              horizontal: r.rw(8),
                              vertical: r.rh(3),
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.errorBg,
                              borderRadius: BorderRadius.circular(r.rw(999)),
                            ),
                            child: Text(
                              'Cancelled',
                              style: GoogleFonts.inter(
                                fontSize: r.sp(10),
                                fontWeight: FontWeight.w700,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                    VGapPx(4),
                    Text(
                      '${OrdersFormatters.orderDate(order.date)} · $itemLabel · ${OrdersFormatters.inr(order.totalAmount)}',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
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
          Row(
            children: [
              Expanded(
                child: _PastOrderActionButton(
                  label: order.isBooking ? 'Book Again' : 'Reorder',
                  icon: LucideIcons.rotateCcw,
                  backgroundColor:
                      AppColors.homeNavActive.withValues(alpha: 0.08),
                  foregroundColor: AppColors.homeNavActive,
                  onTap: onReorder,
                ),
              ),
              HGapPx(10),
              Expanded(
                child: _PastOrderActionButton(
                  label: 'Invoice',
                  icon: LucideIcons.download,
                  backgroundColor: AppColors.homeBg,
                  foregroundColor: AppColors.textSecondary,
                  onTap: onInvoice,
                ),
              ),
            ],
          ),
          if (order.rating != null) ...[
            VGapPx(12),
            _StarRating(rating: order.rating!),
          ],
        ],
      ),
    );
  }
}

class _PastOrderActionButton extends StatelessWidget {
  const _PastOrderActionButton({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(r.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: r.rh(10)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: r.sp(14), color: foregroundColor),
              HGapPx(6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                  color: foregroundColor,
                ),
              ),
            ],
          ),
        ),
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
      children: List.generate(5, (index) {
        final filled = index < rating;
        return Padding(
          padding: EdgeInsets.only(right: r.rw(2)),
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_outline_rounded,
            size: r.sp(18),
            color: filled ? const Color(0xFFF59E0B) : AppColors.border,
          ),
        );
      }),
    );
  }
}
