import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

enum HomeNavItem { home, search, orders, cart, profile }

class HomeBottomNav extends StatelessWidget {
  const HomeBottomNav({
    super.key,
    this.selected = HomeNavItem.home,
    this.onItemSelected,
  });

  final HomeNavItem selected;
  final ValueChanged<HomeNavItem>? onItemSelected;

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
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: LucideIcons.house,
                label: 'Home',
                isSelected: selected == HomeNavItem.home,
                onTap: () => onItemSelected?.call(HomeNavItem.home),
              ),
              _NavItem(
                icon: LucideIcons.search,
                label: 'Search',
                isSelected: selected == HomeNavItem.search,
                onTap: () => onItemSelected?.call(HomeNavItem.search),
              ),
              _NavItem(
                icon: LucideIcons.clipboardList,
                label: 'Orders',
                isSelected: selected == HomeNavItem.orders,
                onTap: () => onItemSelected?.call(HomeNavItem.orders),
              ),
              _NavItem(
                icon: LucideIcons.shoppingCart,
                label: 'Cart',
                isSelected: selected == HomeNavItem.cart,
                onTap: () => onItemSelected?.call(HomeNavItem.cart),
              ),
              _NavItem(
                icon: LucideIcons.user,
                label: 'Profile',
                isSelected: selected == HomeNavItem.profile,
                onTap: () => onItemSelected?.call(HomeNavItem.profile),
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
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color =
        isSelected ? AppColors.homeNavActive : AppColors.textMuted;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: r.rw(56),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: r.sp(22), color: color),
            VGapPx(4),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: r.sp(10),
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
