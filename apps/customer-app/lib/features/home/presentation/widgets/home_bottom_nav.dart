import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

enum HomeNavItem { home, search, categories, cart, profile }

class HomeBottomNav extends StatelessWidget {
  const HomeBottomNav({
    super.key,
    this.selected = HomeNavItem.home,
    this.cartBadgeCount = 0,
    this.onItemSelected,
  });

  final HomeNavItem selected;
  final int cartBadgeCount;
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
            children: [
              Expanded(
                child: _NavItem(
                  icon: LucideIcons.house,
                  label: 'Home',
                  isSelected: selected == HomeNavItem.home,
                  onTap: () => onItemSelected?.call(HomeNavItem.home),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: LucideIcons.compass,
                  label: 'Explore',
                  isSelected: selected == HomeNavItem.search,
                  onTap: () => onItemSelected?.call(HomeNavItem.search),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: LucideIcons.layoutGrid,
                  label: 'Categories',
                  isSelected: selected == HomeNavItem.categories,
                  onTap: () => onItemSelected?.call(HomeNavItem.categories),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: LucideIcons.shoppingCart,
                  label: 'Cart',
                  isSelected: selected == HomeNavItem.cart,
                  badgeCount: cartBadgeCount,
                  onTap: () => onItemSelected?.call(HomeNavItem.cart),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: LucideIcons.user,
                  label: 'Profile',
                  isSelected: selected == HomeNavItem.profile,
                  onTap: () => onItemSelected?.call(HomeNavItem.profile),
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
    final color = isSelected ? AppColors.homeNavActive : AppColors.textMuted;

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
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(badgeCount > 9 ? 4 : 5),
                      vertical: r.rh(2),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.homeNavActive,
                      borderRadius: BorderRadius.circular(r.rw(999)),
                    ),
                    constraints: BoxConstraints(minWidth: r.rw(16)),
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(9),
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.1,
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
