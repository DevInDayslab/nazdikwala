import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../vendor/domain/vendor_profile.dart';
import '../../../core/widgets/powered_by_devindays.dart';
import 'store_cover_carousel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/legal/legal_document_screen.dart';
import '../../../core/network/api_url_resolver.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/resolved_shop_image.dart';
import '../domain/shop_qr.dart';
import '../domain/store_preview_images.dart';

enum StoreMenuItem {
  operatingHours,
  paymentFulfillment,
  riders,
  bookings,
  reviews,
  postJob,
  postedJobs,
  stories,
  posts,
  growthAds,
  offersHappyHour,
  preferences,
  storeProfileQr,
  integrationsBillingBaba,
  logout,
}

class StoreScreen extends StatelessWidget {
  StoreScreen({
    super.key,
    String? shopName,
    this.shopId = ShopQrPreviewData.shopId,
    this.isVerified = true,
    this.bannerImage = StorePreviewImages.shopBanner,
    this.coverMedia = const [],
    this.ownerPhotoImage = StorePreviewImages.ownerProfile,
    this.onMenuItemTap,
    this.onEditBanner,
    this.onEditOwnerPhoto,
    this.onEditProfile,
    this.integrationsBillingBabaSubtitle = 'Billing Baba POS',
  }) : shopName = _normalizeShopName(shopName);

  final String shopName;
  final String shopId;
  final bool isVerified;
  final String bannerImage;
  final List<CoverMediaItem> coverMedia;
  final String ownerPhotoImage;
  final ValueChanged<StoreMenuItem>? onMenuItemTap;
  final VoidCallback? onEditOwnerPhoto;
  final VoidCallback? onEditBanner;
  final VoidCallback? onEditProfile;
  final String integrationsBillingBabaSubtitle;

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

    return _HeaderStatusBar(
      headerHeight: MediaQuery.paddingOf(context).top + r.rh(210),
      child: ColoredBox(
        color: AppColors.background,
        child: Column(
          children: [
            Expanded(
              // The header scrolls away with the menu.
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _StoreHeader(
                      initials: _initials,
                      shopName: shopName,
                      shopId: shopId,
                      isVerified: isVerified,
                      bannerImage: bannerImage,
                      coverMedia: coverMedia,
                      ownerPhotoImage: ownerPhotoImage,
                      onEditBanner: onEditBanner,
                      onEditOwnerPhoto: onEditOwnerPhoto,
                      onEditProfile: onEditProfile,
                    ),
                    Padding(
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
                                onTap: () => onMenuItemTap?.call(
                                  StoreMenuItem.operatingHours,
                                ),
                              ),
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key(
                                  'store_menu_payment_fulfillment',
                                ),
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
                                key: const Key('store_menu_riders'),
                                title: 'Riders',
                                subtitle:
                                    'Saved delivery partners for self-delivery',
                                icon: LucideIcons.bike,
                                iconColor: const Color(0xFF2563EB),
                                iconBackground: const Color(0xFFEFF6FF),
                                onTap: () =>
                                    onMenuItemTap?.call(StoreMenuItem.riders),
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
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key('store_menu_reviews'),
                                title: 'Ratings & reviews',
                                subtitle: 'What customers say about your shop',
                                icon: LucideIcons.star,
                                iconColor: const Color(0xFFD97706),
                                iconBackground: const Color(0xFFFFF7ED),
                                onTap: () =>
                                    onMenuItemTap?.call(StoreMenuItem.reviews),
                              ),
                            ],
                          ),
                          VGapPx(22),
                          _MenuSection(
                            title: 'MARKETING',
                            children: [
                              _StoreMenuTile(
                                key: const Key('store_menu_stories'),
                                title: 'Stories',
                                subtitle: 'Share updates for 24 hours',
                                icon: LucideIcons.circlePlus,
                                iconColor: const Color(0xFFC2410C),
                                iconBackground: const Color(0xFFFFEDD5),
                                onTap: () =>
                                    onMenuItemTap?.call(StoreMenuItem.stories),
                              ),
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key('store_menu_posts'),
                                title: 'Posts',
                                subtitle: 'Photos and captions on Explore',
                                icon: LucideIcons.images,
                                iconColor: const Color(0xFF4338CA),
                                iconBackground: const Color(0xFFE0E7FF),
                                onTap: () =>
                                    onMenuItemTap?.call(StoreMenuItem.posts),
                              ),
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key('store_menu_post_job'),
                                title: 'Post a Job',
                                subtitle: 'Hire local staff under ₹20k/month',
                                icon: LucideIcons.briefcase,
                                iconColor: const Color(0xFF0F766E),
                                iconBackground: const Color(0xFFCCFBF1),
                                onTap: () =>
                                    onMenuItemTap?.call(StoreMenuItem.postJob),
                              ),
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key('store_menu_posted_jobs'),
                                title: 'Posted Jobs',
                                subtitle: 'View applications from candidates',
                                icon: LucideIcons.users,
                                iconColor: const Color(0xFF0369A1),
                                iconBackground: const Color(0xFFE0F2FE),
                                onTap: () => onMenuItemTap?.call(
                                  StoreMenuItem.postedJobs,
                                ),
                              ),
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key('store_menu_growth_ads'),
                                title: 'Growth & Ads',
                                subtitle: 'Boost visibility, track ROI',
                                icon: LucideIcons.chartNoAxesCombined,
                                iconColor: const Color(0xFF7C3AED),
                                iconBackground: const Color(0xFFF5F3FF),
                                onTap: () => onMenuItemTap?.call(
                                  StoreMenuItem.growthAds,
                                ),
                              ),
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key('store_menu_offers'),
                                title: 'Offers & Happy Hour',
                                subtitle: 'Coupons & late night deals',
                                icon: LucideIcons.tag,
                                iconColor: const Color(0xFFEA580C),
                                iconBackground: const Color(0xFFFFF7ED),
                                onTap: () => onMenuItemTap?.call(
                                  StoreMenuItem.offersHappyHour,
                                ),
                              ),
                            ],
                          ),
                          VGapPx(22),
                          _MenuSection(
                            title: 'ACCOUNT',
                            children: [
                              _StoreMenuTile(
                                key: const Key('store_menu_preferences'),
                                title: 'Preferences',
                                subtitle:
                                    'Order alerts, pop-ups & notifications',
                                icon: LucideIcons.slidersHorizontal,
                                iconColor: const Color(0xFFEA580C),
                                iconBackground: const Color(0xFFFFF7ED),
                                onTap: () => onMenuItemTap?.call(
                                  StoreMenuItem.preferences,
                                ),
                              ),
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key('store_menu_profile_qr'),
                                title: 'Store Profile & QR',
                                subtitle: 'Shareable shop poster',
                                icon: LucideIcons.qrCode,
                                iconColor: const Color(0xFF1D4ED8),
                                iconBackground: const Color(0xFFEFF6FF),
                                onTap: () => onMenuItemTap?.call(
                                  StoreMenuItem.storeProfileQr,
                                ),
                              ),
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key('store_menu_integrations_bb'),
                                title: 'Integrations',
                                subtitle: integrationsBillingBabaSubtitle,
                                icon: LucideIcons.link2,
                                iconColor: const Color(0xFF0F766E),
                                iconBackground: const Color(0xFFE6FFFA),
                                onTap: () => onMenuItemTap?.call(
                                  StoreMenuItem.integrationsBillingBaba,
                                ),
                              ),
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key('store_menu_terms'),
                                title: 'Partner Terms',
                                icon: LucideIcons.fileText,
                                iconColor: const Color(0xFF4B5563),
                                iconBackground: const Color(0xFFF3F4F6),
                                onTap: () => LegalDocumentScreen.open(
                                  context,
                                  LegalDocument.terms,
                                ),
                              ),
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key('store_menu_privacy'),
                                title: 'Privacy Policy',
                                icon: LucideIcons.lock,
                                iconColor: const Color(0xFF4B5563),
                                iconBackground: const Color(0xFFF3F4F6),
                                onTap: () => LegalDocumentScreen.open(
                                  context,
                                  LegalDocument.privacy,
                                ),
                              ),
                              VGapPx(10),
                              _StoreMenuTile(
                                key: const Key('store_menu_logout'),
                                title: 'Logout',
                                icon: LucideIcons.logOut,
                                iconColor: AppColors.error,
                                iconBackground: AppColors.errorBg,
                                isDestructive: true,
                                onTap: () =>
                                    onMenuItemTap?.call(StoreMenuItem.logout),
                              ),
                              VGapPx(8),
                              const PoweredByDevInDays(),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Light status bar icons while the dark header is under them, dark ones
/// once it has scrolled away.
class _HeaderStatusBar extends StatefulWidget {
  const _HeaderStatusBar({required this.headerHeight, required this.child});

  final double headerHeight;
  final Widget child;

  @override
  State<_HeaderStatusBar> createState() => _HeaderStatusBarState();
}

class _HeaderStatusBarState extends State<_HeaderStatusBar> {
  var _overHeader = true;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.depth != 0) return false;
        final over = n.metrics.pixels < widget.headerHeight - inset - 8;
        if (over != _overHeader) setState(() => _overHeader = over);
        return false;
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            (_overHeader
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
                .copyWith(statusBarColor: Colors.transparent),
        child: widget.child,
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
    required this.coverMedia,
    required this.ownerPhotoImage,
    this.onEditBanner,
    this.onEditOwnerPhoto,
    this.onEditProfile,
  });

  final String initials;
  final String shopName;
  final String shopId;
  final bool isVerified;
  final String bannerImage;
  final List<CoverMediaItem> coverMedia;
  final String ownerPhotoImage;
  final VoidCallback? onEditBanner;
  final VoidCallback? onEditOwnerPhoto;
  final VoidCallback? onEditProfile;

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
            if (coverMedia.isNotEmpty)
              StoreCoverCarousel(
                key: const Key('store_banner_carousel'),
                media: coverMedia,
              )
            else
              _StoreImage(
                imageUrl: bannerImage,
                key: const Key('store_banner_image'),
                fit: BoxFit.cover,
                fallback: const ColoredBox(color: AppColors.vendorDark),
              ),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x330E1C36),
                      Color(0x730E1C36),
                      Color(0xE00E1C36),
                    ],
                    stops: [0, 0.45, 1],
                  ),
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Store',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(28),
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.15,
                          ),
                        ),
                      ),
                      if (onEditProfile != null)
                        _HeaderEditChip(
                          key: const Key('store_edit_profile'),
                          label: 'Edit profile',
                          icon: LucideIcons.pencil,
                          onTap: onEditProfile!,
                        )
                      else if (onEditBanner != null)
                        _HeaderEditChip(
                          key: const Key('store_edit_banner'),
                          label: 'Change banner',
                          onTap: onEditBanner!,
                        ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _OwnerAvatar(
                        photoUrl: ownerPhotoImage,
                        initials: initials,
                        size: r.rw(64),
                        onEdit: onEditOwnerPhoto,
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
    this.onEdit,
  });

  final String photoUrl;
  final String initials;
  final double size;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatar = Container(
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

    if (onEdit == null) return avatar;

    return SizedBox(
      width: size + r.rw(4),
      height: size + r.rw(4),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: 0,
            bottom: 0,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              child: InkWell(
                key: const Key('store_edit_photo'),
                onTap: onEdit,
                customBorder: const CircleBorder(),
                child: Padding(
                  padding: EdgeInsets.all(r.rw(6)),
                  child: Icon(
                    LucideIcons.camera,
                    size: r.sp(12),
                    color: AppColors.vendorDark,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderEditChip extends StatelessWidget {
  const _HeaderEditChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = LucideIcons.camera,
  });

  final String label;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(r.rw(999)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(999)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(10),
            vertical: r.rh(7),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: r.sp(13), color: Colors.white),
              HGapPx(6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(11.5),
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum StorePhotoSource { gallery, camera }

Future<StorePhotoSource?> showStorePhotoSourceSheet(
  BuildContext context, {
  required String title,
}) {
  return showModalBottomSheet<StorePhotoSource>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.r.radiusXl),
      ),
    ),
    builder: (context) {
      final r = context.r;
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(8), r.rw(8), r.rh(12)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: r.rw(36),
                  height: r.rh(4),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(r.rw(999)),
                  ),
                ),
              ),
              VGapPx(16),
              Padding(
                padding: r.screenPadding,
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w800,
                    color: AppColors.vendorDark,
                  ),
                ),
              ),
              VGapPx(8),
              ListTile(
                key: const Key('store_photo_gallery'),
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.vendorDark,
                ),
                title: Text(
                  'Choose from gallery',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w600,
                    color: AppColors.vendorDark,
                  ),
                ),
                onTap: () => Navigator.pop(context, StorePhotoSource.gallery),
              ),
              ListTile(
                key: const Key('store_photo_camera'),
                leading: const Icon(
                  Icons.photo_camera_outlined,
                  color: AppColors.vendorDark,
                ),
                title: Text(
                  'Take a photo',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w600,
                    color: AppColors.vendorDark,
                  ),
                ),
                onTap: () => Navigator.pop(context, StorePhotoSource.camera),
              ),
            ],
          ),
        ),
      );
    },
  );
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

    if (_isLocalDiskPath(imageUrl)) {
      final localFile = File(imageUrl);
      if (!localFile.existsSync()) return fallback;
      return Image(
        image: FileImage(localFile),
        key: ValueKey(
          '${localFile.path}:${localFile.lastModifiedSync().millisecondsSinceEpoch}',
        ),
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    final resolved = ApiUrlResolver.resolve(imageUrl);
    if (resolved == null) return fallback;

    return ResolvedShopImage(source: resolved, fit: fit, fallback: fallback);
  }
}

bool _isLocalDiskPath(String value) {
  if (value.startsWith('http://') || value.startsWith('https://')) {
    return false;
  }
  if (value.startsWith('assets/') || value.startsWith('/v1/')) {
    return false;
  }
  return true;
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
            'VERIFIED',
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
