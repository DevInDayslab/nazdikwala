import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../home/presentation/widgets/home_card_image.dart';

class ProfileHeroCard extends StatelessWidget {
  const ProfileHeroCard({
    super.key,
    required this.name,
    required this.phone,
    required this.email,
    required this.avatarUrl,
    required this.isPremium,
    required this.onEdit,
    this.footer,
  });

  final String name;
  final String phone;
  final String email;
  final String? avatarUrl;
  final bool isPremium;
  final VoidCallback onEdit;

  /// Joined to the bottom of the card (the premium strip).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(56);

    final details = Padding(
      padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(16), r.rw(12), r.rh(16)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.tile,
            ),
            child: HomeCardImage(
              width: avatarSize,
              height: avatarSize,
              imageColor: AppColors.homeNavActive,
              placeholderIcon: LucideIcons.user,
              imageUrl: avatarUrl,
              borderRadius: BorderRadius.circular(avatarSize / 2),
            ),
          ),
          HGapPx(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                    height: 1.2,
                  ),
                ),
                VGapPx(4),
                Text(
                  phone,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (isPremium) ...[
                  VGapPx(8),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(7),
                      vertical: r.rh(3),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warningBg,
                      borderRadius: BorderRadius.circular(r.rw(999)),
                    ),
                    child: Text(
                      'Premium',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(10),
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandOrange,
                      ),
                    ),
                  ),
                ],
                VGapPx(2),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          HGapPx(8),
          _CircleActionButton(icon: LucideIcons.pencil, onTap: onEdit),
        ],
      ),
    );

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusXl),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.10),
            blurRadius: r.rw(18),
            offset: Offset(0, r.rh(6)),
          ),
        ],
      ),
      // Drawn on top so the premium strip does not cover it.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r.radiusXl),
        border: Border.all(color: AppColors.navySoft, width: 1.2),
      ),
      child: Column(children: [details, ?footer]),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({required this.icon, required this.onTap});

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
            color: AppColors.tile,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: r.iconSm, color: AppColors.navy),
        ),
      ),
    );
  }
}

class ProfileQuickStats extends StatelessWidget {
  const ProfileQuickStats({
    super.key,
    required this.ordersCount,
    required this.wishlistCount,
    required this.onOrdersTap,
    required this.onWishlistTap,
    this.wishlistLabel = 'Wishlist',
    this.ordersLoading = false,
    this.bookingsCount,
    this.bookingsLoading = false,
    this.onBookingsTap,
    this.walletValue,
    this.onWalletTap,
  });

  final int ordersCount;
  final int wishlistCount;
  final VoidCallback onOrdersTap;
  final VoidCallback onWishlistTap;
  final String wishlistLabel;
  final bool ordersLoading;

  /// Shown only when [onBookingsTap] is set.
  final int? bookingsCount;
  final bool bookingsLoading;
  final VoidCallback? onBookingsTap;

  /// Shown only when [onWalletTap] is set.
  final String? walletValue;
  final VoidCallback? onWalletTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final tiles = <Widget>[
      _StatCell(
        icon: LucideIcons.package,
        label: 'Orders',
        value: '$ordersCount',
        isLoading: ordersLoading,
        skeletonKey: const Key('profile-orders-skeleton'),
        onTap: onOrdersTap,
      ),
      if (onBookingsTap != null)
        _StatCell(
          icon: LucideIcons.calendar,
          label: 'Bookings',
          value: '${bookingsCount ?? 0}',
          isLoading: bookingsLoading,
          onTap: onBookingsTap!,
        ),
      if (onWalletTap != null)
        _StatCell(
          icon: LucideIcons.wallet,
          label: 'Wallet',
          value: walletValue ?? '₹0',
          onTap: onWalletTap!,
        ),
      _StatCell(
        icon: LucideIcons.heart,
        label: wishlistLabel,
        value: '$wishlistCount',
        onTap: onWishlistTap,
      ),
    ];

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0) HGapPx(8),
              Expanded(child: tiles[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.isLoading = false,
    this.skeletonKey,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool isLoading;
  final Key? skeletonKey;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusLg);

    return Semantics(
      button: true,
      label: '$label $value',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radius,
          border: Border.all(color: AppColors.navySoft, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(4),
                r.rh(10),
                r.rw(4),
                r.rh(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: r.sp(20), color: AppColors.navy),
                  VGapPx(6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  VGapPx(2),
                  if (isLoading)
                    _ProfileSkeletonBar(
                      key: skeletonKey,
                      width: r.rw(22),
                      height: r.sp(14),
                    )
                  else
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(13.5),
                        fontWeight: FontWeight.w800,
                        color: AppColors.brandOrange,
                        height: 1.2,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileSkeletonBar extends StatefulWidget {
  const _ProfileSkeletonBar({
    super.key,
    required this.width,
    required this.height,
  });

  final double width;
  final double height;

  @override
  State<_ProfileSkeletonBar> createState() => _ProfileSkeletonBarState();
}

class _ProfileSkeletonBarState extends State<_ProfileSkeletonBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(4),
        ),
        child: SizedBox(width: widget.width, height: widget.height),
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

    return Semantics(
      button: true,
      label: 'Go Premium. City-wide search and price history',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFF8A3D), AppColors.brandOrange],
          ),
        ),
        child: ClipRect(
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onUpgrade,
              child: Stack(
                children: [
                  Positioned(
                    right: r.rw(-24),
                    top: r.rh(-30),
                    child: _PremiumGlow(size: r.rw(110)),
                  ),
                  Positioned(
                    right: r.rw(60),
                    bottom: r.rh(-40),
                    child: _PremiumGlow(size: r.rw(70)),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      r.rw(14),
                      r.rh(16),
                      r.rw(14),
                      r.rh(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: r.rw(46),
                          height: r.rw(46),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Icon(
                            LucideIcons.crown,
                            size: r.sp(22),
                            color: AppColors.brandOrange,
                          ),
                        ),
                        HGapPx(12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Go Premium',
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(17),
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              VGapPx(2),
                              Text(
                                'City-wide search & price history',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(12.5),
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ],
                          ),
                        ),
                        HGapPx(8),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.rw(12),
                            vertical: r.rh(8),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Upgrade',
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(12.5),
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.brandOrange,
                                ),
                              ),
                              HGapPx(4),
                              Icon(
                                LucideIcons.arrowRight,
                                size: r.sp(14),
                                color: AppColors.brandOrange,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PremiumGlow extends StatelessWidget {
  const _PremiumGlow({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.12),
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
      padding: r.screenPadding.copyWith(top: r.rh(18), bottom: r.rh(8)),
      child: Text(
        title,
        style: GoogleFonts.figtree(
          fontSize: r.sp(15),
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
          height: 1.2,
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
                  indent: r.rw(44),
                  color: AppColors.border.withValues(alpha: 0.7),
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
    this.subtitleLoading = false,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool isDestructive;
  final bool showChevron;
  final Widget? trailing;
  final bool subtitleLoading;
}

class ProfileMenuTile extends StatelessWidget {
  const ProfileMenuTile({super.key, required this.item});

  final ProfileMenuItem item;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = item.isDestructive ? AppColors.error : AppColors.textPrimary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(12),
          ),
          child: Row(
            children: [
              if (item.icon != null) ...[
                Container(
                  width: r.rw(34),
                  height: r.rw(34),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(r.rw(10)),
                    color:
                        (item.isDestructive
                                ? AppColors.error
                                : AppColors.homeNavActive)
                            .withValues(alpha: 0.08),
                  ),
                  child: Icon(
                    item.icon,
                    size: r.sp(17),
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
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                    if (item.subtitleLoading) ...[
                      VGapPx(4),
                      _ProfileSkeletonBar(width: r.rw(56), height: r.rh(11)),
                    ] else if (item.subtitle != null) ...[
                      VGapPx(2),
                      Text(
                        item.subtitle!,
                        style: GoogleFonts.figtree(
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
    this.actions,
  });

  final String title;
  final Widget child;
  final Widget? floatingAction;
  final List<Widget>? actions;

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
              padding: r.headerPadding(bottom: 8),
              child: Row(
                children: [
                  AppBackButton(),
                  SizedBox(width: r.headerBackGap),
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(22),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                  ),
                  ...?actions,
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
    this.actionLabel,
    this.onAction,
    this.illustration,
  });

  /// Overrides the illustration otherwise picked from [icon].
  final String? illustration;

  final String title;
  final String? subtitle;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// The shared illustration for this kind of empty screen. Errors keep the
  /// plain icon.
  String? get _illustration =>
      illustration ??
      switch (icon) {
        LucideIcons.tag => 'ads',
        LucideIcons.ban => 'blocked-user',
        LucideIcons.heart => 'saved',
        LucideIcons.utensils => 'dining',
        LucideIcons.calendarCheck => 'service',
        LucideIcons.searchX ||
        LucideIcons.briefcase ||
        LucideIcons.wrench => 'not_found',
        LucideIcons.package ||
        LucideIcons.ticket ||
        LucideIcons.wallet => 'orders',
        LucideIcons.bellRing ||
        LucideIcons.messageCircle ||
        LucideIcons.inbox => 'inbox',
        _ => null,
      };

  /// The illustration, or the icon until its file is added to assets.
  Widget _art(BuildContext context) {
    final r = context.r;
    final badge = Container(
      width: r.rw(84),
      height: r.rw(84),
      decoration: const BoxDecoration(
        color: AppColors.navySoft,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: r.sp(34), color: AppColors.navy),
    );
    final name = _illustration;
    if (name == null) return badge;
    return Image.asset(
      'assets/images/empty/$name.png',
      height: r.rw(180),
      cacheHeight: 600,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => badge,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    // A little above the middle: dead centre reads as sitting low under a
    // header.
    return Align(
      alignment: const Alignment(0, -0.33),
      child: SingleChildScrollView(
        padding: r.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _art(context),
            VGapPx(18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(17),
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            if (subtitle != null) ...[
              VGapPx(6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              VGapPx(20),
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(24),
                    vertical: r.rh(12),
                  ),
                ),
                child: Text(
                  actionLabel!,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// White rounded card that groups rows, used across profile sub-screens.
class ProfileCard extends StatelessWidget {
  const ProfileCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusXl),
        border: Border.all(color: AppColors.navySoft),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Soft navy square holding a row icon.
class ProfileIconTile extends StatelessWidget {
  const ProfileIconTile({
    super.key,
    required this.icon,
    this.color = AppColors.navy,
    this.background = AppColors.navySoft,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      width: r.rw(42),
      height: r.rw(42),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(r.radiusMd),
      ),
      child: Icon(icon, size: r.sp(19), color: color),
    );
  }
}
