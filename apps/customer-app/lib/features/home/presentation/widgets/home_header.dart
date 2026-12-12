import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../home_address.dart';
import '../../../../core/routing/routes.dart';
import '../../../onboarding/application/onboarding_provider.dart';
import 'home_card_image.dart';
import '../../../profile/application/profile_provider.dart';
import '../../../messages/presentation/widgets/messages_icon_button.dart';

class HomeTopBar extends ConsumerWidget {
  const HomeTopBar({super.key, this.onLocationTap, this.onHero = false});

  final VoidCallback? onLocationTap;

  /// Drawn over the hero image or navy: text turns white.
  final bool onHero;

  /// Height the bar needs, including its own vertical padding.
  static double heightFor(BuildContext context) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    final text = (scaler.scale(r.sp(18)) + scaler.scale(r.sp(12))) * 1.25;
    return math.max(text, 48) + r.rh(2) * 2 + 2;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final profile = ref.watch(profileProvider);
    final location = ref.watch(onboardingProvider);
    final line = homeAddressLine(location);
    final ink = onHero ? Colors.white : AppColors.navy;

    return Padding(
      padding: r.homePadding.copyWith(top: r.rh(2), bottom: r.rh(2)),
      child: Row(
        children: [
          _Avatar(
            imageUrl: profile.profileImageUrl,
            onTap: () => context.go(AppRoutes.profile),
          ),
          HGapPx(10),
          Container(
            width: 1,
            height: r.rh(32),
            color: onHero ? Colors.white30 : AppColors.border,
          ),
          HGapPx(10),
          Expanded(
            child: InkWell(
              key: const Key('home-location-button'),
              onTap: onLocationTap,
              borderRadius: BorderRadius.circular(r.rw(8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          homeLocationName(location),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.headline(context, color: ink),
                        ),
                      ),
                      Icon(LucideIcons.chevronDown, size: r.iconSm, color: ink),
                    ],
                  ),
                  if (line.isNotEmpty)
                    Text(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption(
                        context,
                        color: onHero ? Colors.white70 : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
          _CircleIconButton(
            key: const Key('home-favourites-button'),
            icon: LucideIcons.heart,
            onTap: () => context.push(AppRoutes.profileWishlist),
          ),
          const MessagesIconButton(),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.imageUrl, required this.onTap});

  final String? imageUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(36);
    final url = imageUrl;

    return GestureDetector(
      key: const Key('home-avatar-button'),
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.navySoft,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(color: AppColors.cardShadow, blurRadius: 8),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: url != null && url.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    memCacheWidth: cachePx(
                      size,
                      MediaQuery.devicePixelRatioOf(context),
                    ),
                    fadeInDuration: Duration.zero,
                    placeholder: (_, _) => const _AvatarFallback(),
                    errorWidget: (_, _, _) => const _AvatarFallback(),
                  )
                : const _AvatarFallback(),
          ),
          Positioned(
            right: -r.rw(2),
            bottom: -r.rw(2),
            child: Container(
              padding: EdgeInsets.all(r.rw(3)),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: AppColors.cardShadow, blurRadius: 4),
                ],
              ),
              child: Icon(
                LucideIcons.menu,
                size: r.sp(10),
                color: AppColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback();

  @override
  Widget build(BuildContext context) {
    return Icon(
      LucideIcons.user,
      color: AppColors.navy,
      size: context.r.iconMd,
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(r.radiusMd),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: Container(
            width: r.rw(34),
            height: r.rw(34),
            decoration: BoxDecoration(
              color: AppColors.navySoft,
              borderRadius: BorderRadius.circular(r.radiusMd),
            ),
            child: Icon(icon, size: r.sp(17), color: AppColors.navy),
          ),
        ),
      ),
    );
  }
}

class HomeSectionLabel extends StatelessWidget {
  const HomeSectionLabel({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.homePadding.copyWith(top: 0, bottom: 0),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.figtree(
                fontSize: r.sp(20),
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: AppColors.homeNavy,
              ),
            ),
            if (subtitle != null) ...[
              VGapPx(2),
              Text(
                subtitle!,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  height: 1.2,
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
