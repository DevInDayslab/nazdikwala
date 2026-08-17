import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../cart/data/cart_formatters.dart';
import '../../data/services_models.dart';

class ServiceCategoryChips extends StatelessWidget {
  const ServiceCategoryChips({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
  });

  final List<ServiceCategory> categories;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: categories.map((category) {
          final selected = category.id == selectedId;
          return Padding(
            padding: EdgeInsets.only(right: r.rw(8)),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onSelected(category.id),
                borderRadius: BorderRadius.circular(r.rw(999)),
                child: Ink(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(14),
                    vertical: r.rh(10),
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.homeNavActive
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(r.rw(999)),
                    border: Border.all(
                      color: selected
                          ? AppColors.homeNavActive
                          : AppColors.border.withValues(alpha: 0.9),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (selected) ...[
                        Icon(
                          category.icon,
                          size: r.sp(14),
                          color: Colors.white,
                        ),
                        HGapPx(6),
                      ],
                      Text(
                        category.label,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class ServiceProviderCard extends StatelessWidget {
  const ServiceProviderCard({
    super.key,
    required this.provider,
  });

  final ServiceProvider provider;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(52);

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
          ClipRRect(
            borderRadius: BorderRadius.circular(avatarSize / 2),
            child: provider.imageUrl != null
                ? Image.network(
                    provider.imageUrl!,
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
                  provider.name,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(4),
                Text(
                  '${provider.rating}★ (${provider.reviewCount})',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                VGapPx(2),
                Text(
                  '${provider.experienceYears} yrs experience',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                if (provider.isAvailableToday) ...[
                  VGapPx(4),
                  Text(
                    '● Available today',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w600,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarFallback(AppResponsive r, double size) {
    return Container(
      width: size,
      height: size,
      color: provider.imageColor,
      child: Icon(
        LucideIcons.user,
        size: r.sp(22),
        color: Colors.white,
      ),
    );
  }
}

class ServicePricingList extends StatelessWidget {
  const ServicePricingList({
    super.key,
    required this.items,
  });

  final List<ServicePricingItem> items;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pricing',
            style: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(10),
          ...items.map((item) {
            return Padding(
              padding: EdgeInsets.only(bottom: r.rh(8)),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(14),
                  vertical: r.rh(12),
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(r.radiusMd),
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.85),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.label,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      CartFormatters.inr(item.price),
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class ServiceDatePicker extends StatelessWidget {
  const ServiceDatePicker({
    super.key,
    required this.dates,
    required this.selectedDate,
    required this.onSelected,
  });

  final List<ServiceDateOption> dates;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.calendar,
                size: r.sp(16),
                color: AppColors.textSecondary,
              ),
              HGapPx(8),
              Text(
                'Select Date',
                style: GoogleFonts.inter(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          VGapPx(12),
          Row(
            children: dates.map((date) {
              final selected = _isSameDay(date.date, selectedDate);
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: date == dates.last ? 0 : r.rw(8),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onSelected(date.date),
                      borderRadius: BorderRadius.circular(r.radiusMd),
                      child: Ink(
                        padding: EdgeInsets.symmetric(vertical: r.rh(10)),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.homeNavActive
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(r.radiusMd),
                          border: Border.all(
                            color: selected
                                ? AppColors.homeNavActive
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              date.dayLabel,
                              style: GoogleFonts.inter(
                                fontSize: r.sp(11),
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? Colors.white70
                                    : AppColors.textMuted,
                              ),
                            ),
                            VGapPx(4),
                            Text(
                              date.dateLabel,
                              style: GoogleFonts.inter(
                                fontSize: r.sp(15),
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class ServiceTimeSlotGrid extends StatelessWidget {
  const ServiceTimeSlotGrid({
    super.key,
    required this.title,
    required this.slots,
    required this.selectedSlot,
    required this.onSelected,
  });

  final String title;
  final List<ServiceTimeSlot> slots;
  final String? selectedSlot;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: slots.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: r.rh(8),
              crossAxisSpacing: r.rw(8),
              childAspectRatio: 2.4,
            ),
            itemBuilder: (context, index) {
              final slot = slots[index];
              final selected = slot.label == selectedSlot;
              final enabled = slot.isAvailable;

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: enabled ? () => onSelected(slot.label) : null,
                  borderRadius: BorderRadius.circular(r.radiusMd),
                  child: Ink(
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.homeNavActive
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(r.radiusMd),
                      border: Border.all(
                        color: selected
                            ? AppColors.homeNavActive
                            : AppColors.border.withValues(alpha: 0.9),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        slot.label,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w700,
                          color: !enabled
                              ? AppColors.textMuted.withValues(alpha: 0.45)
                              : selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class ServiceBookNowBar extends StatelessWidget {
  const ServiceBookNowBar({super.key, required this.onBook});

  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.screenPadding.left,
        r.rh(12),
        r.screenPadding.right,
        r.rh(12),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: FilledButton(
          onPressed: onBook,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.homeNavActive,
            foregroundColor: Colors.white,
            minimumSize: Size(double.infinity, r.rh(52)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.radiusLg),
            ),
          ),
          child: Text(
            'Book Now',
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
