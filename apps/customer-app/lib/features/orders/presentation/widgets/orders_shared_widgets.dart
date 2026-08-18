import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/orders_models.dart';

class OrdersHeader extends StatelessWidget {
  const OrdersHeader({
    super.key,
    required this.subtitle,
  });

  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(8), bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Orders',
            style: GoogleFonts.inter(
              fontSize: r.sp(22),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            VGapPx(2),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class OrdersSearchBar extends StatelessWidget {
  const OrdersSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: GoogleFonts.inter(
          fontSize: r.sp(13),
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'Search by product, store or order ID',
          hintStyle: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w400,
            color: AppColors.textMuted,
          ),
          prefixIcon: Icon(
            LucideIcons.search,
            size: r.sp(18),
            color: AppColors.textMuted,
          ),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                  icon: Icon(
                    LucideIcons.x,
                    size: r.sp(16),
                    color: AppColors.textMuted,
                  ),
                )
              : null,
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(12),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(r.radiusLg),
            borderSide: BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(r.radiusLg),
            borderSide: BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(r.radiusLg),
            borderSide: const BorderSide(
              color: AppColors.homeNavActive,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

class OrdersFilterChips extends StatelessWidget {
  const OrdersFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final OrdersFilter selected;
  final ValueChanged<OrdersFilter> onSelected;

  static const _labels = {
    OrdersFilter.all: 'All',
    OrdersFilter.inProgress: 'In progress',
    OrdersFilter.delivered: 'Delivered',
    OrdersFilter.cancelled: 'Cancelled',
  };

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      height: r.rh(36),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: r.screenPadding.copyWith(top: 0, bottom: 0),
        itemCount: OrdersFilter.values.length,
        separatorBuilder: (_, _) => HGapPx(8),
        itemBuilder: (context, index) {
          final filter = OrdersFilter.values[index];
          final isSelected = filter == selected;

          return Material(
            color: isSelected ? AppColors.homeNavActive : AppColors.surface,
            borderRadius: BorderRadius.circular(r.rw(999)),
            child: InkWell(
              onTap: () => onSelected(filter),
              borderRadius: BorderRadius.circular(r.rw(999)),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(14),
                  vertical: r.rh(8),
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(r.rw(999)),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.homeNavActive
                        : AppColors.border,
                  ),
                ),
                child: Text(
                  _labels[filter]!,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class OrdersSectionHeader extends StatelessWidget {
  const OrdersSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(4), bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          if (subtitle != null) ...[
            VGapPx(2),
            Text(
              subtitle!,
              style: GoogleFonts.inter(
                fontSize: r.sp(11),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class OrderCardShell extends StatelessWidget {
  const OrderCardShell({
    super.key,
    required this.child,
    this.statusBar,
    this.onTap,
  });

  final Widget child;
  final Widget? statusBar;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r.radiusLg),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.75),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: r.rw(10),
                  offset: Offset(0, r.rh(3)),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?statusBar,
                Padding(
                  padding: EdgeInsets.all(r.rw(14)),
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OrderStatusBar extends StatelessWidget {
  const OrderStatusBar({
    super.key,
    required this.label,
    required this.accentColor,
    required this.backgroundColor,
    this.subtitle,
    this.trailing,
    this.leadingIcon,
  });

  final String label;
  final String? subtitle;
  final Color accentColor;
  final Color backgroundColor;
  final Widget? trailing;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(14),
        vertical: r.rh(10),
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          left: BorderSide(color: accentColor, width: 3),
        ),
      ),
      child: Row(
        children: [
          if (leadingIcon != null) ...[
            Icon(leadingIcon, size: r.sp(16), color: accentColor),
            HGapPx(8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
                if (subtitle != null) ...[
                  VGapPx(2),
                  Text(
                    subtitle!,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({
    super.key,
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  final String label;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(8),
        vertical: r.rh(4),
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(r.rw(999)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: r.sp(10),
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class OrderActionButton extends StatelessWidget {
  const OrderActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.primary = false,
    this.expanded = true,
  });

  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool primary;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    final button = Material(
      color: primary
          ? AppColors.homeNavActive
          : AppColors.homeBg,
      borderRadius: BorderRadius.circular(r.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: r.rh(10)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: r.sp(14),
                  color: primary ? Colors.white : AppColors.textSecondary,
                ),
                HGapPx(6),
              ],
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w700,
                  color: primary ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!expanded) {
      return button;
    }

    return Expanded(child: button);
  }
}

class OrdersEmptyState extends StatelessWidget {
  const OrdersEmptyState({
    super.key,
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: r.rw(72),
              height: r.rw(72),
              decoration: BoxDecoration(
                color: AppColors.homeNavActive.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.packageOpen,
                size: r.sp(32),
                color: AppColors.homeNavActive,
              ),
            ),
            VGapPx(16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (subtitle != null) ...[
              VGapPx(6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w400,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
