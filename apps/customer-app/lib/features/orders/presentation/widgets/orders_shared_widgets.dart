import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'Orders',
            style: GoogleFonts.inter(
              fontSize: r.sp(24),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class OrdersTabSwitcher extends StatelessWidget {
  const OrdersTabSwitcher({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final OrdersTab selected;
  final ValueChanged<OrdersTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(4)),
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(r.radiusXl),
      ),
      child: Row(
        children: [
          _TabButton(
            label: 'Active',
            selected: selected == OrdersTab.active,
            onTap: () => onChanged(OrdersTab.active),
          ),
          _TabButton(
            label: 'Past Orders',
            selected: selected == OrdersTab.past,
            onTap: () => onChanged(OrdersTab.past),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r.radiusXl),
          child: Ink(
            padding: EdgeInsets.symmetric(vertical: r.rh(10)),
            decoration: BoxDecoration(
              color: selected ? AppColors.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(r.radiusXl),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: r.rw(6),
                        offset: Offset(0, r.rh(2)),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class OrdersHelpButton extends StatelessWidget {
  const OrdersHelpButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.homeNavActive,
          side: BorderSide(color: AppColors.border.withValues(alpha: 0.9)),
          minimumSize: Size(double.infinity, r.rh(48)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.radiusLg),
          ),
          backgroundColor: AppColors.surface,
        ),
        icon: Icon(Icons.help_outline, size: r.sp(18)),
        label: Text(
          'Need Help?',
          style: GoogleFonts.inter(
            fontSize: r.sp(14),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
