import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

enum VendorNavItem { dashboard, orders, catalog, messages, store }

class VendorBottomNav extends StatelessWidget {
  const VendorBottomNav({
    super.key,
    this.selected = VendorNavItem.dashboard,
    this.messagesBadgeCount = 0,
    this.onItemSelected,
  });

  final VendorNavItem selected;
  final int messagesBadgeCount;
  final ValueChanged<VendorNavItem>? onItemSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: r.rw(8),
            offset: Offset(0, -r.rh(2)),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: r.rh(8)),
          child: Row(
            children: [
              Expanded(
                child: _NavItem(
                  icon: LucideIcons.layoutDashboard,
                  label: 'Dashboard',
                  isSelected: selected == VendorNavItem.dashboard,
                  onTap: () => onItemSelected?.call(VendorNavItem.dashboard),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: LucideIcons.clipboardList,
                  label: 'Orders',
                  isSelected: selected == VendorNavItem.orders,
                  onTap: () => onItemSelected?.call(VendorNavItem.orders),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: LucideIcons.layoutGrid,
                  label: 'Catalog',
                  isSelected: selected == VendorNavItem.catalog,
                  onTap: () => onItemSelected?.call(VendorNavItem.catalog),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: LucideIcons.messageCircle,
                  label: 'Messages',
                  isSelected: selected == VendorNavItem.messages,
                  badgeCount: messagesBadgeCount,
                  onTap: () => onItemSelected?.call(VendorNavItem.messages),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: LucideIcons.store,
                  label: 'Store',
                  isSelected: selected == VendorNavItem.store,
                  onTap: () => onItemSelected?.call(VendorNavItem.store),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    this.badgeCount = 0,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final int badgeCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = isSelected ? AppColors.brandOrange : AppColors.textMuted;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, size: r.sp(22), color: color),
              if (badgeCount > 0)
                Positioned(
                  right: -r.rw(6),
                  top: -r.rh(4),
                  child: Container(
                    constraints: BoxConstraints(minWidth: r.rw(16)),
                    height: r.rw(16),
                    padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(r.rw(999)),
                      border: Border.all(color: AppColors.surface, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      badgeCount > 9 ? '9+' : '$badgeCount',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(9),
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          VGapPx(4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(10),
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
