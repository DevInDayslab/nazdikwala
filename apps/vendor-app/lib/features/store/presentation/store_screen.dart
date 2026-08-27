import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/network/api_url_resolver.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/resolved_shop_image.dart';
import '../domain/shop_qr.dart';
import '../domain/store_preview_images.dart';

enum StoreMenuItem {
  operatingHours,
  paymentFulfillment,
  bookings,
  postJob,
  postedJobs,
  growthAds,
  offersHappyHour,
  storeProfileQr,
  logout,
}

class StoreScreen extends StatelessWidget {
  StoreScreen({
    super.key,
    String? shopName,
    this.shopId = ShopQrPreviewData.shopId,
    this.isVerified = true,
    this.bannerImage = StorePreviewImages.shopBanner,
    this.ownerPhotoImage = StorePreviewImages.ownerProfile,
    this.onMenuItemTap,
  }) : shopName = _normalizeShopName(shopName);

  final String shopName;
  final String shopId;
  final bool isVerified;
  final String bannerImage;
  final String ownerPhotoImage;
  final ValueChanged<StoreMenuItem>? onMenuItemTap;

  static String _normalizeShopName(String? value) {
    if (value == null) return 'Your shop';
    final trimmed = value.trim();
    return trimmed.isEmpty ? 'Your shop' : trimmed;
  }

  String get _initials {
    final parts = shopName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'YS';
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return ColoredBox(
      color: AppColors.background,
      child: Column(
        children: [
          _StoreHeader(
            initials: _initials,
            shopName: shopName,
            shopId: shopId,
            isVerified: isVerified,
            bannerImage: bannerImage,
            ownerPhotoImage: ownerPhotoImage,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: r.screenInsets(top: r.rh(20), bottom: r.rh(24)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MenuSection(
                    title: 'BUSINESS OPERATIONS',
                    children: [
                      _StoreMenuTile(
                        key: const Key('store_menu_operating_hours'),
                        title: 'Operating Hours & Timings',
                        subtitle: "Define shop's daily schedule",
                        icon: LucideIcons.clock3,
                        iconColor: const Color(0xFF2563EB),
                        iconBackground: const Color(0xFFEFF6FF),
                        onTap: () =>
                            onMenuItemTap?.call(StoreMenuItem.operatingHours),
                      ),
                      VGapPx(10),
                      _StoreMenuTile(
                        key: const Key('store_menu_payment_fulfillment'),
                        title: 'Payment & Fulfillment',
                        subtitle: 'UPI, delivery & pickup rules',
                        icon: LucideIcons.creditCard,
                        iconColor: const Color(0xFF16A34A),
                        iconBackground: const Color(0xFFECFDF5),
                        onTap: () => onMenuItemTap?.call(
                          StoreMenuItem.paymentFulfillment,
                        ),
                      ),
                      VGapPx(10),
                      _StoreMenuTile(
                        key: const Key('store_menu_bookings'),
                        title: 'Bookings',
                        subtitle: 'Table & service booking requests',
                        icon: LucideIcons.calendarCheck,
                        iconColor: const Color(0xFF9333EA),
                        iconBackground: const Color(0xFFF3E8FF),
                        onTap: () =>
                            onMenuItemTap?.call(StoreMenuItem.bookings),
                      ),
                    ],
                  ),
                  VGapPx(22),
                  _MenuSection(
                    title: 'MARKETING',
                    children: [
                      _StoreMenuTile(
                        key: const Key('store_menu_post_job'),
                        title: 'Post a Job',
                        subtitle: 'Hire local staff under ₹20k/month',
                        icon: LucideIcons.briefcase,
                        iconColor: const Color(0xFF0F766E),
                        iconBackground: const Color(0xFFCCFBF1),
                        onTap: () => onMenuItemTap?.call(StoreMenuItem.postJob),
                      ),
                      VGapPx(10),
                      _StoreMenuTile(
                        key: const Key('store_menu_posted_jobs'),
                        title: 'Posted Jobs',
                        subtitle: 'View applications from candidates',
                        icon: LucideIcons.users,
                        iconColor: const Color(0xFF0369A1),
                        iconBackground: const Color(0xFFE0F2FE),
                        onTap: () =>
                            onMenuItemTap?.call(StoreMenuItem.postedJobs),
                      ),
                      VGapPx(10),
                      _StoreMenuTile(
                        key: const Key('store_menu_growth_ads'),
                        title: 'Growth & Ads',
                        subtitle: 'Boost visibility, track ROI',
                        icon: LucideIcons.chartNoAxesCombined,
                        iconColor: const Color(0xFF7C3AED),
                        iconBackground: const Color(0xFFF5F3FF),
                        onTap: () =>
                            onMenuItemTap?.call(StoreMenuItem.growthAds),
                      ),
                      VGapPx(10),
                      _StoreMenuTile(
                        key: const Key('store_menu_offers'),
                        title: 'Offers & Happy Hour',
                        subtitle: 'Coupons & late night deals',
                        icon: LucideIcons.tag,
                        iconColor: const Color(0xFFEA580C),
                        iconBackground: const Color(0xFFFFF7ED),
                        onTap: () =>
                            onMenuItemTap?.call(StoreMenuItem.offersHappyHour),
                      ),
                    ],
                  ),
                  VGapPx(22),
                  _MenuSection(
                    title: 'ACCOUNT',
                    children: [
                      _StoreMenuTile(
                        key: const Key('store_menu_profile_qr'),
                        title: 'Store Profile & QR',
                        subtitle: 'Shareable shop poster',
                        icon: LucideIcons.qrCode,
                        iconColor: const Color(0xFF1D4ED8),
                        iconBackground: const Color(0xFFEFF6FF),
                        onTap: () =>
                            onMenuItemTap?.call(StoreMenuItem.storeProfileQr),
                      ),
                      VGapPx(10),
                      _StoreMenuTile(
                        key: const Key('store_menu_logout'),
                        title: 'Logout',
                        icon: LucideIcons.logOut,
                        iconColor: AppColors.error,
                        iconBackground: AppColors.errorBg,
                        isDestructive: true,
                        onTap: () => onMenuItemTap?.call(StoreMenuItem.logout),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreHeader extends StatelessWidget {
  const _StoreHeader({
    required this.initials,
    required this.shopName,
    required this.shopId,
    required this.isVerified,
    required this.bannerImage,
    required this.ownerPhotoImage,
  });

  final String initials;
  final String shopName;
  final String shopId;
  final bool isVerified;
  final String bannerImage;
  final String ownerPhotoImage;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final topInset = MediaQuery.paddingOf(context).top;

    return ClipRRect(
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(r.rw(28))),
      child: SizedBox(
        width: double.infinity,
        height: topInset + r.rh(210),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _StoreImage(
              imageUrl: bannerImage,
              key: const Key('store_banner_image'),
              fit: BoxFit.cover,
              fallback: const ColoredBox(color: AppColors.vendorDark),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x990E1C36),
                    Color(0xCC0E1C36),
                    Color(0xF20E1C36),
                  ],
                  stops: [0, 0.45, 1],
                ),
              ),
            ),
            Padding(
              padding: r.screenInsets(
                top: topInset + r.rh(12),
                bottom: r.rh(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Store',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(28),
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _OwnerAvatar(
                        photoUrl: ownerPhotoImage,
                        initials: initials,
                        size: r.rw(64),
                      ),
                      HGapPx(14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shopName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: r.sp(17),
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            VGapPx(4),
                            Text(
                              'Shop ID: $shopId',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: r.sp(12.5),
                                fontWeight: FontWeight.w500,
                                color: AppColors.vendorDarkTextMuted,
                              ),
                            ),
                            if (isVerified) ...[
                              VGapPx(8),
                              const _VerifiedBadge(),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerAvatar extends StatelessWidget {
  const _OwnerAvatar({
    required this.photoUrl,
    required this.initials,
    required this.size,
  });

  final String photoUrl;
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: _StoreImage(
          imageUrl: photoUrl,
          key: const Key('store_owner_photo'),
          fit: BoxFit.cover,
          fallback: ColoredBox(
            color: AppColors.brandOrange,
            child: Center(
              child: Text(
                initials,
                style: GoogleFonts.inter(
                  fontSize: r.sp(18),
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StoreImage extends ConsumerWidget {
  const _StoreImage({
    super.key,
    required this.imageUrl,
    required this.fit,
    required this.fallback,
  });

  final String imageUrl;
  final BoxFit fit;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (imageUrl.isEmpty) return fallback;
    if (imageUrl.startsWith('assets/')) {
      return Image.asset(
        imageUrl,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    final localFile = File(imageUrl);
    if (localFile.existsSync()) {
      return Image.file(
        localFile,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    final resolved = ApiUrlResolver.resolve(imageUrl);
    if (resolved == null) return fallback;

    return ResolvedShopImage(
      source: resolved,
      fit: fit,
      fallback: fallback,
    );
  }
}

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(10), vertical: r.rh(6)),
      decoration: BoxDecoration(
        color: AppColors.success,
        borderRadius: BorderRadius.circular(r.rw(999)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.circleCheck, size: r.sp(12), color: Colors.white),
          HGapPx(5),
          Text(
            'VERIFIED VENDOR',
            style: GoogleFonts.inter(
              fontSize: r.sp(10),
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuSection extends StatelessWidget {
  const _MenuSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: r.sp(11),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: AppColors.textMuted,
          ),
        ),
        VGapPx(10),
        ...children,
      ],
    );
  }
}

class _StoreMenuTile extends StatelessWidget {
  const _StoreMenuTile({
    super.key,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    this.subtitle,
    this.onTap,
    this.isDestructive = false,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final VoidCallback? onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final titleColor = isDestructive ? AppColors.error : AppColors.textPrimary;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r.rw(14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r.rw(14)),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(14),
              vertical: r.rh(14),
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r.rw(14)),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.9),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: r.rw(44),
                  height: r.rw(44),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: iconBackground,
                    borderRadius: BorderRadius.circular(r.rw(12)),
                  ),
                  child: Icon(icon, size: r.sp(20), color: iconColor),
                ),
                HGapPx(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      if (subtitle != null) ...[
                        VGapPx(4),
                        Text(
                          subtitle!,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                HGapPx(8),
                Icon(
                  LucideIcons.chevronRight,
                  size: r.sp(18),
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
