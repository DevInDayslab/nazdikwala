import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../cart/data/cart_formatters.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/services_models.dart';

List<BoxShadow> _softShadow(AppResponsive r) {
  return [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: r.rw(10),
      offset: Offset(0, r.rh(3)),
    ),
  ];
}

String _providerMeta(ServiceProvider provider) {
  final parts = <String>['(${provider.reviewCount})'];
  if (provider.completedOrdersCount > 0) {
    parts.add('${provider.completedOrdersCount} jobs');
  } else if (provider.experienceYears != null) {
    parts.add('${provider.experienceYears} yrs exp');
  }
  return parts.join('  ·  ');
}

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
      physics: const BouncingScrollPhysics(),
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: [
          for (var i = 0; i < categories.length; i++) ...[
            if (i > 0) HGapPx(8),
            _CategoryChip(
              category: categories[i],
              selected: categories[i].id == selectedId,
              onTap: () => onSelected(categories[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final ServiceCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusXl),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(8),
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.homeNavActive : AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusXl),
            border: Border.all(
              color: selected ? AppColors.homeNavActive : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                category.icon,
                size: r.sp(14),
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
              HGapPx(6),
              Text(
                category.label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textPrimary,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ServiceProviderCard extends StatelessWidget {
  const ServiceProviderCard({
    super.key,
    required this.provider,
    this.onCall,
    this.onTap,
    this.selected = false,
  });

  final ServiceProvider provider;
  final VoidCallback? onCall;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(56);
    final card = Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(
          color: selected
              ? AppColors.homeNavActive
              : AppColors.border.withValues(alpha: 0.85),
        ),
        boxShadow: _softShadow(r),
      ),
      child: Row(
        children: [
          HomeCardImage(
            width: avatarSize,
            height: avatarSize,
            imageColor: provider.imageColor,
            placeholderIcon: LucideIcons.user,
            imageUrl: provider.imageUrl,
            borderRadius: BorderRadius.circular(avatarSize / 2),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  provider.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.2,
                    letterSpacing: -0.2,
                  ),
                ),
                VGapPx(6),
                Row(
                  children: [
                    Icon(
                      LucideIcons.star,
                      size: r.sp(12),
                      color: AppColors.warning,
                    ),
                    HGapPx(4),
                    Text(
                      provider.rating.toStringAsFixed(1),
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    HGapPx(4),
                    Flexible(
                      child: Text(
                        _providerMeta(provider),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                if (provider.isAvailableToday) ...[
                  VGapPx(8),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(8),
                      vertical: r.rh(4),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.successBg,
                      borderRadius: BorderRadius.circular(r.rw(999)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: r.rw(6),
                          height: r.rw(6),
                          decoration: const BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        HGapPx(6),
                        Text(
                          'Available today',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(11),
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onCall != null) ...[
            HGapPx(8),
            _IconActionButton(
              icon: LucideIcons.phone,
              onTap: onCall!,
            ),
          ],
        ],
      ),
    );
    if (onTap == null) {
      return card;
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: card,
      ),
    );
  }
}

class _IconActionButton extends StatelessWidget {
  const _IconActionButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: r.rw(38),
          height: r.rw(38),
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: r.rw(6),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: r.iconSm,
            color: AppColors.homeNavActive,
          ),
        ),
      ),
    );
  }
}

class ServicePricingList extends StatelessWidget {
  const ServicePricingList({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<ServicePricingItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Pricing'),
          VGapPx(12),
          ...items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final selected = index == selectedIndex;
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == items.length - 1 ? 0 : r.rh(8),
              ),
              child: _PricingRow(
                item: item,
                selected: selected,
                onTap: () => onSelected(index),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _PricingRow extends StatelessWidget {
  const _PricingRow({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ServicePricingItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(14),
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.homeNavActive.withValues(alpha: 0.06)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(
              color: selected
                  ? AppColors.homeNavActive
                  : AppColors.border.withValues(alpha: 0.85),
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              _SelectionDot(selected: selected),
              HGapPx(12),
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
                  color: selected
                      ? AppColors.homeNavActive
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionDot extends StatelessWidget {
  const _SelectionDot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(18);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.homeNavActive : Colors.transparent,
        border: Border.all(
          color: selected ? AppColors.homeNavActive : AppColors.border,
          width: 1.5,
        ),
      ),
      child: selected
          ? Icon(LucideIcons.check, size: r.sp(11), color: Colors.white)
          : null,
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
          const _SectionTitle(
            title: 'Select date',
            icon: LucideIcons.calendar,
          ),
          VGapPx(12),
          Row(
            children: [
              for (var i = 0; i < dates.length; i++) ...[
                if (i > 0) HGapPx(8),
                Expanded(
                  child: _DateCard(
                    date: dates[i],
                    selected: _isSameDay(dates[i].date, selectedDate),
                    onTap: () => onSelected(dates[i].date),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _DateCard extends StatelessWidget {
  const _DateCard({
    required this.date,
    required this.selected,
    required this.onTap,
  });

  final ServiceDateOption date;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(vertical: r.rh(12)),
          decoration: BoxDecoration(
            color: selected ? AppColors.homeNavActive : AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(
              color: selected ? AppColors.homeNavActive : AppColors.border,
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
                      ? Colors.white.withValues(alpha: 0.78)
                      : AppColors.textMuted,
                ),
              ),
              VGapPx(4),
              Text(
                date.dateLabel,
                style: GoogleFonts.inter(
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ServiceTimeSlotGrid extends StatelessWidget {
  const ServiceTimeSlotGrid({
    super.key,
    required this.subtitle,
    required this.slots,
    required this.selectedSlot,
    required this.onSelected,
  });

  final String subtitle;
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
          const _SectionTitle(
            title: 'Select time',
            icon: LucideIcons.clock,
          ),
          VGapPx(4),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          VGapPx(12),
          Wrap(
            spacing: r.rw(8),
            runSpacing: r.rh(8),
            children: slots.map((slot) {
              final selected = slot.label == selectedSlot;
              return _TimeChip(
                label: slot.label,
                selected: selected,
                enabled: slot.isAvailable,
                onTap: () => onSelected(slot.label),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final width = (MediaQuery.sizeOf(context).width -
            r.screenPadding.left * 2 -
            r.rw(16)) /
        3;

    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(r.radiusLg),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(vertical: r.rh(12)),
            decoration: BoxDecoration(
              color: !enabled
                  ? AppColors.homeBg
                  : selected
                      ? AppColors.homeNavActive
                      : AppColors.surface,
              borderRadius: BorderRadius.circular(r.radiusLg),
              border: Border.all(
                color: !enabled
                    ? AppColors.border.withValues(alpha: 0.7)
                    : selected
                        ? AppColors.homeNavActive
                        : AppColors.border,
              ),
            ),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w700,
                color: !enabled
                    ? AppColors.textMuted.withValues(alpha: 0.5)
                    : selected
                        ? Colors.white
                        : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ServiceBookNowBar extends StatelessWidget {
  const ServiceBookNowBar({
    super.key,
    required this.onBook,
    required this.serviceLabel,
    required this.price,
  });

  final VoidCallback onBook;
  final String serviceLabel;
  final int price;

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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: r.rw(10),
            offset: Offset(0, -r.rh(2)),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    serviceLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    CartFormatters.inr(price),
                    style: GoogleFonts.inter(
                      fontSize: r.sp(18),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            HGapPx(12),
            FilledButton(
              onPressed: onBook,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.homeNavActive,
                foregroundColor: Colors.white,
                minimumSize: Size(r.rw(148), r.rh(48)),
                padding: EdgeInsets.symmetric(horizontal: r.rw(22)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.radiusLg),
                ),
              ),
              child: Text(
                'Book Now',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.icon});

  final String title;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: r.sp(16), color: AppColors.homeNavActive),
          HGapPx(8),
        ],
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: r.sp(16),
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}
