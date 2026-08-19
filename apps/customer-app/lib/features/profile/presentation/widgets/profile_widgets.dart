import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class ProfileHeroCard extends StatelessWidget {
  const ProfileHeroCard({
    super.key,
    required this.name,
    required this.phone,
    required this.email,
    required this.avatarUrl,
    required this.isPremium,
    required this.onEdit,
  });

  final String name;
  final String phone;
  final String email;
  final String avatarUrl;
  final bool isPremium;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(68);

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.homeNavy,
            AppColors.homeNavActive,
          ],
        ),
        borderRadius: BorderRadius.circular(r.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.homeNavy.withValues(alpha: 0.2),
            blurRadius: r.rw(14),
            offset: Offset(0, r.rh(5)),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(avatarSize / 2),
                    child: Image.network(
                      avatarUrl,
                      width: avatarSize,
                      height: avatarSize,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _avatarFallback(r, avatarSize),
                    ),
                  ),
                  if (isPremium)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        padding: EdgeInsets.all(r.rw(4)),
                        decoration: const BoxDecoration(
                          color: AppColors.brandOrange,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          LucideIcons.crown,
                          size: r.sp(12),
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              HGapPx(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(18),
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      phone,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    VGapPx(2),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(r.radiusMd),
                child: InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(r.radiusMd),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(10),
                      vertical: r.rh(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.pencil,
                          size: r.sp(14),
                          color: Colors.white,
                        ),
                        HGapPx(4),
                        Text(
                          'Edit',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (isPremium) ...[
            VGapPx(12),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(12),
                vertical: r.rh(8),
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(r.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.sparkles,
                    size: r.sp(14),
                    color: AppColors.brandOrange,
                  ),
                  HGapPx(8),
                  Text(
                    'Nazdikwala Premium member',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _avatarFallback(AppResponsive r, double size) {
    return Container(
      width: size,
      height: size,
      color: Colors.white.withValues(alpha: 0.2),
      child: Icon(
        LucideIcons.user,
        size: r.sp(28),
        color: Colors.white,
      ),
    );
  }
}

class ProfileQuickStats extends StatelessWidget {
  const ProfileQuickStats({
    super.key,
    required this.ordersCount,
    required this.wishlistCount,
    required this.walletBalance,
    required this.onOrdersTap,
    required this.onWishlistTap,
    required this.onWalletTap,
  });

  final int ordersCount;
  final int wishlistCount;
  final String walletBalance;
  final VoidCallback onOrdersTap;
  final VoidCallback onWishlistTap;
  final VoidCallback onWalletTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              label: 'Orders',
              value: '$ordersCount',
              icon: LucideIcons.package,
              onTap: onOrdersTap,
            ),
          ),
          HGapPx(10),
          Expanded(
            child: _StatCard(
              label: 'Wishlist',
              value: '$wishlistCount',
              icon: LucideIcons.heart,
              onTap: onWishlistTap,
            ),
          ),
          HGapPx(10),
          Expanded(
            child: _StatCard(
              label: 'Wallet',
              value: walletBalance,
              icon: LucideIcons.wallet,
              onTap: onWalletTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(r.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(10),
            vertical: r.rh(12),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
          ),
          child: Column(
            children: [
              Icon(icon, size: r.sp(18), color: AppColors.homeNavActive),
              VGapPx(6),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              VGapPx(2),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(10),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfilePremiumBanner extends StatelessWidget {
  const ProfilePremiumBanner({
    super.key,
    required this.isPremium,
    this.onUpgrade,
  });

  final bool isPremium;
  final VoidCallback? onUpgrade;

  @override
  Widget build(BuildContext context) {
    if (isPremium) {
      return const SizedBox.shrink();
    }

    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2A2D7A), Color(0xFF4B4FA8)],
        ),
        borderRadius: BorderRadius.circular(r.radiusLg),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      LucideIcons.crown,
                      size: r.sp(16),
                      color: AppColors.brandOrange,
                    ),
                    HGapPx(6),
                    Text(
                      'Go Premium',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                VGapPx(4),
                Text(
                  'City-wide search & price history',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          FilledButton(
            onPressed: onUpgrade,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandOrange,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(14),
                vertical: r.rh(8),
              ),
            ),
            child: Text(
              'Upgrade',
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileSectionTitle extends StatelessWidget {
  const ProfileSectionTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(4), bottom: r.rh(8)),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: r.sp(13),
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class ProfileMenuGroup extends StatelessWidget {
  const ProfileMenuGroup({super.key, required this.items});

  final List<ProfileMenuItem> items;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        children: List.generate(items.length, (index) {
          final item = items[index];
          return Column(
            children: [
              ProfileMenuTile(item: item),
              if (index < items.length - 1)
                Divider(
                  height: 1,
                  indent: r.rw(52),
                  color: AppColors.border.withValues(alpha: 0.9),
                ),
            ],
          );
        }),
      ),
    );
  }
}

class ProfileMenuItem {
  const ProfileMenuItem({
    required this.label,
    this.subtitle,
    this.icon,
    this.onTap,
    this.isDestructive = false,
    this.showChevron = true,
    this.trailing,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool isDestructive;
  final bool showChevron;
  final Widget? trailing;
}

class ProfileMenuTile extends StatelessWidget {
  const ProfileMenuTile({super.key, required this.item});

  final ProfileMenuItem item;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color =
        item.isDestructive ? AppColors.error : AppColors.textPrimary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(13),
          ),
          child: Row(
            children: [
              if (item.icon != null) ...[
                Container(
                  width: r.rw(32),
                  height: r.rw(32),
                  decoration: BoxDecoration(
                    color: item.isDestructive
                        ? AppColors.errorBg
                        : AppColors.homeBg,
                    borderRadius: BorderRadius.circular(r.radiusSm),
                  ),
                  child: Icon(
                    item.icon,
                    size: r.sp(16),
                    color: item.isDestructive
                        ? AppColors.error
                        : AppColors.homeNavActive,
                  ),
                ),
                HGapPx(12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                    if (item.subtitle != null) ...[
                      VGapPx(2),
                      Text(
                        item.subtitle!,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (item.trailing != null)
                item.trailing!
              else if (item.showChevron)
                Icon(
                  LucideIcons.chevronRight,
                  size: r.sp(16),
                  color: AppColors.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileSubScreenScaffold extends StatelessWidget {
  const ProfileSubScreenScaffold({
    super.key,
    required this.title,
    required this.child,
    this.floatingAction,
  });

  final String title;
  final Widget child;
  final Widget? floatingAction;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      floatingActionButton: floatingAction,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: r.screenPadding.copyWith(top: r.rh(8), bottom: 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      LucideIcons.arrowLeft,
                      size: r.iconMd,
                      color: AppColors.textPrimary,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  HGapPx(12),
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(20),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class ProfileEmptyState extends StatelessWidget {
  const ProfileEmptyState({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = LucideIcons.inbox,
  });

  final String title;
  final String? subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: r.sp(40), color: AppColors.textMuted),
            VGapPx(12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(15),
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
                  fontSize: r.sp(12),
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
