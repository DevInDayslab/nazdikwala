import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../messages/presentation/widgets/messages_icon_button.dart';
import '../../../visual_search/presentation/visual_search_camera_modal.dart';
import 'home_category_row.dart';
import 'home_promo_cards.dart';
import 'home_quick_searches.dart';

class HomeLandingSection extends StatelessWidget {
  const HomeLandingSection({
    super.key,
    required this.location,
    this.avatarUrl,
    this.onSearchTap,
    this.onLocationTap,
    this.onShopIdTap,
    this.onScanQrTap,
    this.onNearYouTap,
    this.onGoBeyondTap,
    this.onQuickSearchTap,
    this.onComingSoon,
  });

  final String location;
  final String? avatarUrl;
  final VoidCallback? onSearchTap;
  final VoidCallback? onLocationTap;
  final VoidCallback? onShopIdTap;
  final VoidCallback? onScanQrTap;
  final VoidCallback? onNearYouTap;
  final VoidCallback? onGoBeyondTap;
  final ValueChanged<String>? onQuickSearchTap;
  final ValueChanged<String>? onComingSoon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _LandingHeader(
          location: location,
          avatarUrl: avatarUrl,
          onLocationTap: onLocationTap,
        ),
        VGapPx(16),
        _LandingSearchBar(onSearchTap: onSearchTap),
        VGapPx(12),
        _LandingAiCard(onTap: onSearchTap),
        VGapPx(16),
        HomeCategoryRow(
          items: [
            HomeCategoryItem(
              icon: LucideIcons.store,
              label: 'Shop',
              iconColor: AppColors.categoryShop,
              iconBgColor: AppColors.categoryShopBg,
              imageAsset: HomeCategoryAssets.shop,
              onTap: () => context.push(AppRoutes.shopsNearYou),
            ),
            HomeCategoryItem(
              icon: LucideIcons.wrench,
              label: 'Services',
              iconColor: AppColors.categoryServices,
              iconBgColor: AppColors.categoryServicesBg,
              imageAsset: HomeCategoryAssets.services,
              onTap: () => context.push(AppRoutes.urbanServices),
            ),
            HomeCategoryItem(
              icon: LucideIcons.briefcase,
              label: 'Jobs',
              iconColor: AppColors.categoryJobs,
              iconBgColor: AppColors.categoryJobsBg,
              imageAsset: HomeCategoryAssets.jobs,
              onTap: () => context.push(AppRoutes.jobsNearYou),
            ),
            HomeCategoryItem(
              icon: LucideIcons.utensils,
              label: 'Food',
              iconColor: AppColors.categoryFood,
              iconBgColor: AppColors.categoryFoodBg,
              imageAsset: HomeCategoryAssets.food,
              onTap: () => context.push(
                '${AppRoutes.shopsNearYou}?category=restaurant-food',
              ),
            ),
            HomeCategoryItem(
              icon: LucideIcons.ticket,
              label: 'Fun',
              iconColor: AppColors.categoryFun,
              iconBgColor: AppColors.categoryFunBg,
              imageAsset: HomeCategoryAssets.fun,
              onTap: () => context.push(AppRoutes.localEvents),
            ),
            HomeCategoryItem(
              icon: LucideIcons.building2,
              label: 'Stay',
              iconColor: AppColors.categoryStay,
              iconBgColor: AppColors.categoryStayBg,
              imageAsset: HomeCategoryAssets.stay,
              onTap: () => context.push(
                '${AppRoutes.shopsNearYou}?category=hotels-stays',
              ),
            ),
          ],
        ),
        VGapPx(16),
        HomePromoCards(
          onNearYouTap: onNearYouTap,
          onGoBeyondTap: onGoBeyondTap,
        ),
        VGapPx(16),
        _LandingQuickSearches(onSearchTap: onQuickSearchTap),
        VGapPx(14),
        _LandingUtilityRow(onShopIdTap: onShopIdTap, onScanQrTap: onScanQrTap),
        VGapPx(16),
        const _LandingTrustRow(),
        VGapPx(8),
      ],
    );
  }
}

class _LandingHeader extends StatelessWidget {
  const _LandingHeader({
    required this.location,
    required this.avatarUrl,
    this.onLocationTap,
  });

  final String location;
  final String? avatarUrl;
  final VoidCallback? onLocationTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(4), bottom: 0),
      child: Column(
        children: [
          Row(
            children: [
              Flexible(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onLocationTap,
                    borderRadius: BorderRadius.circular(r.radiusXl),
                    child: Ink(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.rw(8),
                        vertical: r.rh(4),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(r.radiusXl),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.mapPin,
                            size: r.sp(13),
                            color: AppColors.brandOrange,
                          ),
                          HGapPx(5),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        location,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.figtree(
                                          fontSize: r.sp(10),
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      LucideIcons.chevronDown,
                                      size: r.sp(9),
                                      color: AppColors.textPrimary,
                                    ),
                                  ],
                                ),
                                Text(
                                  'Change',
                                  style: GoogleFonts.figtree(
                                    fontSize: r.sp(8),
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.brandOrange,
                                    height: 1.1,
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
              const Spacer(),
              _HeaderIconButton(
                icon: LucideIcons.bell,
                showDot: true,
                onTap: () {},
              ),
              HGapPx(8),
              const MessagesIconButton(),
              HGapPx(8),
              GestureDetector(
                onTap: () => context.go(AppRoutes.profile),
                child: _ProfileAvatar(avatarUrl: avatarUrl),
              ),
            ],
          ),
          VGapPx(16),
          const HomeBrandTitle(fontSizeDesign: 30),
          VGapPx(6),
          Text(
            AppConstants.tagline,
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({this.avatarUrl});

  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = r.rw(18);
    final url = avatarUrl?.trim();

    if (url != null && url.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.border,
        backgroundImage: NetworkImage(url),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.homeNavActive.withValues(alpha: 0.12),
      child: Icon(
        LucideIcons.user,
        size: r.sp(16),
        color: AppColors.homeNavActive,
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    this.showDot = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: r.rw(36),
              height: r.rw(36),
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: r.rw(8),
                    offset: Offset(0, r.rh(2)),
                  ),
                ],
              ),
              child: Icon(icon, size: r.iconSm, color: AppColors.textPrimary),
            ),
            if (showDot)
              Positioned(
                top: r.rh(2),
                right: r.rw(2),
                child: Container(
                  width: r.rw(7),
                  height: r.rw(7),
                  decoration: const BoxDecoration(
                    color: AppColors.brandOrange,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LandingSearchBar extends StatelessWidget {
  const _LandingSearchBar({this.onSearchTap});

  final VoidCallback? onSearchTap;

  void _openSearch(BuildContext context) {
    if (onSearchTap != null) {
      onSearchTap!();
      return;
    }
    context.go(AppRoutes.search);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(4)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(
          color: AppColors.brandOrange.withValues(alpha: 0.55),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandOrange.withValues(alpha: 0.08),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _openSearch(context),
                borderRadius: BorderRadius.circular(r.radiusMd),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(12),
                    vertical: r.rh(7),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.sparkles,
                        size: r.sp(17),
                        color: AppColors.homeNavActive,
                      ),
                      HGapPx(8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Ask anything...',
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(14),
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                height: 1.15,
                              ),
                            ),
                            Text(
                              'Products, services, jobs, food, hotels or Shop ID',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(11),
                                fontWeight: FontWeight.w400,
                                color: AppColors.textMuted,
                                height: 1.25,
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
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => VisualSearchCameraModal.show(context),
              borderRadius: BorderRadius.circular(r.radiusSm),
              child: Container(
                width: r.rw(36),
                height: r.rw(36),
                margin: EdgeInsets.only(right: r.rw(6)),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(r.radiusSm),
                ),
                child: Icon(
                  LucideIcons.camera,
                  size: r.sp(15),
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _openSearch(context),
              borderRadius: BorderRadius.circular(r.radiusMd),
              child: Container(
                height: r.rh(44),
                padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
                decoration: BoxDecoration(
                  color: AppColors.brandOrange,
                  borderRadius: BorderRadius.circular(r.radiusMd),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brandOrange.withValues(alpha: 0.3),
                      blurRadius: r.rw(6),
                      offset: Offset(0, r.rh(2)),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.zap, size: r.sp(15), color: Colors.white),
                    HGapPx(5),
                    Text(
                      'Quick Find',
                      style: GoogleFonts.figtree(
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
    );
  }
}

class _LandingAiCard extends StatelessWidget {
  const _LandingAiCard({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r.radiusLg),
          child: Ink(
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(14),
              vertical: r.rh(12),
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(r.radiusLg),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: r.rw(28),
                  height: r.rw(28),
                  decoration: const BoxDecoration(
                    color: AppColors.homeAiAccent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.bot,
                    size: r.sp(14),
                    color: Colors.white,
                  ),
                ),
                HGapPx(10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                      children: [
                        const TextSpan(text: "Hi! I'm "),
                        TextSpan(
                          text: 'Nazdi AI',
                          style: GoogleFonts.figtree(
                            fontWeight: FontWeight.w700,
                            color: AppColors.homeAiAccent,
                          ),
                        ),
                        const TextSpan(
                          text: ' 👋 Need help finding something?',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LandingQuickSearches extends StatelessWidget {
  const _LandingQuickSearches({this.onSearchTap});

  final ValueChanged<String>? onSearchTap;

  static const _searches = [
    'AC repair near me',
    'Part-time job near me',
    'Cheap hotel under ₹1000',
    'Plumber near me',
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: r.screenPadding.copyWith(top: 0, bottom: 0),
          child: Row(
            children: [
              Icon(
                LucideIcons.zap,
                size: r.sp(14),
                color: AppColors.brandOrange,
              ),
              HGapPx(6),
              Expanded(
                child: Text(
                  'Quick searches',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                'See all >',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        VGapPx(10),
        SizedBox(
          height: r.rh(52),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            itemCount: _searches.length,
            separatorBuilder: (_, _) => HGapPx(8),
            itemBuilder: (context, index) {
              final label = _searches[index];
              return HomeQuickSearchChip(
                label: label,
                onTap: () => onSearchTap?.call(label),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _LandingUtilityRow extends StatelessWidget {
  const _LandingUtilityRow({this.onShopIdTap, this.onScanQrTap});

  final VoidCallback? onShopIdTap;
  final VoidCallback? onScanQrTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onShopIdTap,
                  borderRadius: BorderRadius.circular(r.radiusXl),
                  child: Ink(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(6),
                      vertical: r.rh(6),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(r.radiusXl),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: r.rw(40),
                          height: r.rw(40),
                          decoration: BoxDecoration(
                            color: AppColors.brandOrange,
                            borderRadius: BorderRadius.circular(r.radiusSm),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'ID',
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(13),
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        HGapPx(10),
                        Expanded(
                          child: Text(
                            'Enter Shop ID',
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(13),
                              fontWeight: FontWeight.w400,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        Container(
                          width: r.rw(36),
                          height: r.rw(36),
                          decoration: const BoxDecoration(
                            color: AppColors.brandOrange,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            LucideIcons.arrowRight,
                            size: r.iconSm,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            HGapPx(10),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onScanQrTap,
                borderRadius: BorderRadius.circular(r.radiusXl),
                child: Ink(
                  width: r.rw(48),
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(6),
                    vertical: r.rh(6),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(r.radiusXl),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Center(
                    child: Icon(
                      LucideIcons.qrCode,
                      size: r.sp(20),
                      color: AppColors.brandOrange,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LandingTrustRow extends StatelessWidget {
  const _LandingTrustRow();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _TrustItem(
            icon: LucideIcons.shieldCheck,
            label: 'Trusted\nSellers',
            color: AppColors.promoGreen,
            r: r,
          ),
          _TrustItem(
            icon: LucideIcons.tag,
            label: 'Best\nPrices',
            color: AppColors.brandOrange,
            r: r,
          ),
          _TrustItem(
            icon: LucideIcons.zap,
            label: 'Fast &\nEasy',
            color: AppColors.categoryJobs,
            r: r,
          ),
          _TrustItem(
            icon: LucideIcons.headphones,
            label: '24×7\nSupport',
            color: AppColors.categoryShop,
            r: r,
          ),
        ],
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.r,
  });

  final IconData icon;
  final String label;
  final Color color;
  final AppResponsive r;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: r.rw(36),
          height: r.rw(36),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: r.sp(16), color: color),
        ),
        VGapPx(6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.figtree(
            fontSize: r.sp(10),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}
