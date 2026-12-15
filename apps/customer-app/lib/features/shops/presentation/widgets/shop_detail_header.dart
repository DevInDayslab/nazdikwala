import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_circle_button.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/shops_models.dart';
import 'shop_cover_carousel.dart';

class ShopDetailHero extends StatelessWidget {
  const ShopDetailHero({
    super.key,
    required this.shop,
    required this.isFavorite,
    required this.onBack,
    required this.onFavoriteToggle,
    required this.onShare,
    required this.onMore,
  });

  final ShopItem shop;
  final bool isFavorite;
  final VoidCallback onBack;
  final VoidCallback onFavoriteToggle;
  final VoidCallback onShare;
  final VoidCallback onMore;

  static double coverHeightFor(AppResponsive r) => r.rh(268);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final topInset = MediaQuery.paddingOf(context).top;
    final coverHeight = coverHeightFor(r);
    final photo = shop.coverImageUrl ?? shop.imageUrl;
    final hasPhoto =
        shop.coverMedia.isNotEmpty || (photo != null && photo.isNotEmpty);

    return Stack(
      children: [
        if (shop.coverMedia.isNotEmpty)
          ShopCoverCarousel(
            media: shop.coverMedia,
            height: coverHeight,
            imageColor: shop.imageColor,
            placeholderIcon: shop.placeholderIcon,
          )
        else if (hasPhoto)
          HomeCardImage(
            width: double.infinity,
            height: coverHeight,
            imageColor: shop.imageColor,
            placeholderIcon: shop.placeholderIcon,
            imageUrl: photo,
            borderRadius: BorderRadius.zero,
          )
        else
          _NoPhotoBackdrop(height: coverHeight, topInset: topInset),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: topInset + r.rh(88),
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x800B1035), Colors.transparent],
                ),
              ),
            ),
          ),
        ),
        if (hasPhoto)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0x5512184A),
                      Color(0xD90B1035),
                    ],
                    stops: [0, 0.45, 1],
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.screenPadding.left,
                    r.rh(56),
                    r.screenPadding.right,
                    r.rh(40),
                  ),
                  child: _ShopBannerOverlay(shop: shop),
                ),
              ),
            ),
          ),
        Positioned(
          top: topInset + r.rh(8),
          left: r.screenPadding.left,
          right: r.screenPadding.right,
          child: Row(
            children: [
              ShopDetailGlassButton(icon: CupertinoIcons.back, onTap: onBack),
              const Spacer(),
              ShopDetailGlassButton(
                icon: LucideIcons.heart,
                filled: isFavorite,
                onTap: onFavoriteToggle,
              ),
              HGapPx(8),
              ShopDetailGlassButton(icon: LucideIcons.qrCode, onTap: onShare),
              HGapPx(8),
              ShopDetailGlassButton(
                icon: LucideIcons.ellipsisVertical,
                onTap: onMore,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ShopBannerOverlay extends StatelessWidget {
  const _ShopBannerOverlay({required this.shop});

  final ShopItem shop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final title = shop.offer ?? shop.category ?? shop.name;
    final isOpen = shop.isOpen == true;
    final isBusy = shop.isBusy;
    final statusText = isOpen
        ? shop.statusLabel
        : '${shop.statusLabel} • ${shop.reopenLabel}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.figtree(
            fontSize: r.sp(shop.offer != null ? 16 : 18),
            fontWeight: FontWeight.w800,
            color: Colors.white,
            height: 1.2,
            shadows: const [Shadow(color: Color(0x66000000), blurRadius: 8)],
          ),
        ),
        VGapPx(4),
        Text(
          statusText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.figtree(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w700,
            color: isBusy
                ? const Color(0xFFFBBF24)
                : isOpen
                ? const Color(0xFF4ADE80)
                : const Color(0xFFF87171),
            height: 1.2,
            shadows: const [Shadow(color: Color(0x66000000), blurRadius: 6)],
          ),
        ),
      ],
    );
  }
}

class ShopDetailGlassButton extends StatelessWidget {
  const ShopDetailGlassButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.filled = false,
    this.onLightBackground = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool filled;
  final bool onLightBackground;

  @override
  Widget build(BuildContext context) {
    if (!onLightBackground) {
      return GlassCircleButton(icon: icon, onTap: onTap, filled: filled);
    }
    final r = context.r;

    return SizedBox(
      width: r.rw(40),
      height: r.rw(40),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Ink(
            decoration: const BoxDecoration(
              color: AppColors.navySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              filled ? Icons.favorite_rounded : icon,
              size: r.sp(17),
              color: filled ? AppColors.error : AppColors.navy,
            ),
          ),
        ),
      ),
    );
  }
}

class ShopDetailCompactBar extends StatelessWidget {
  const ShopDetailCompactBar({
    super.key,
    required this.shop,
    required this.isFavorite,
    required this.visible,
    required this.onBack,
    required this.onFavoriteToggle,
    required this.onShare,
    required this.onMore,
  });

  final ShopItem shop;
  final bool isFavorite;
  final bool visible;
  final VoidCallback onBack;
  final VoidCallback onFavoriteToggle;
  final VoidCallback onShare;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final topInset = MediaQuery.paddingOf(context).top;

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: visible ? 1 : 0,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: r.rw(10),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              r.headerLeadingInset,
              topInset + r.rh(6),
              r.screenPadding.right,
              r.rh(10),
            ),
            child: Row(
              children: [
                AppBackButton(onPressed: onBack),
                SizedBox(width: r.headerBackGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        shop.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(16),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      VGapPx(4),
                      ShopOpenStatusChip(shop: shop),
                    ],
                  ),
                ),
                ShopDetailGlassButton(
                  icon: LucideIcons.heart,
                  filled: isFavorite,
                  onLightBackground: true,
                  onTap: onFavoriteToggle,
                ),
                HGapPx(8),
                ShopDetailGlassButton(
                  icon: LucideIcons.qrCode,
                  onLightBackground: true,
                  onTap: onShare,
                ),
                HGapPx(8),
                ShopDetailGlassButton(
                  icon: LucideIcons.ellipsisVertical,
                  onLightBackground: true,
                  onTap: onMore,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ShopOpenStatusChip extends StatelessWidget {
  const ShopOpenStatusChip({super.key, required this.shop});

  final ShopItem shop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isOpen = shop.isOpen == true;
    final isBusy = shop.isBusy;
    final accent = isBusy
        ? AppColors.warning
        : isOpen
        ? AppColors.promoGreen
        : AppColors.error;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(8), vertical: r.rh(3)),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(r.radiusXl),
      ),
      child: Text(
        isBusy
            ? 'Busy'
            : isOpen
            ? (shop.openTill != null
                  ? 'Open till ${shop.openTill}'
                  : shop.statusLabel)
            : shop.reopenLabel,
        style: GoogleFonts.figtree(
          fontSize: r.sp(10),
          fontWeight: FontWeight.w700,
          color: accent,
        ),
      ),
    );
  }
}

class ShopDetailInfoCard extends StatelessWidget {
  const ShopDetailInfoCard({
    super.key,
    required this.shop,
    required this.onInfo,
    required this.onChat,
    this.onCall,
    this.onDirections,
    this.onBook,
  });

  final ShopItem shop;
  final VoidCallback onInfo;
  final VoidCallback onChat;

  /// Each action tile is shown only when its callback is set.
  final VoidCallback? onCall;
  final VoidCallback? onDirections;
  final VoidCallback? onBook;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final location = [
      if (shop.distance != null) shop.distance,
      if (shop.locality != null) shop.locality,
    ].join('  •  ');
    final (statusText, statusColor) = _status();
    final actions = <_ActionTile>[
      _ActionTile(
        icon: LucideIcons.messageCircle,
        label: 'Chat',
        onTap: onChat,
      ),
      if (onCall != null)
        _ActionTile(icon: LucideIcons.phone, label: 'Call', onTap: onCall!),
      if (onDirections != null)
        _ActionTile(
          icon: LucideIcons.navigation,
          label: 'Directions',
          onTap: onDirections!,
        ),
      if (onBook != null)
        _ActionTile(icon: LucideIcons.calendar, label: 'Book', onTap: onBook!),
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(16), r.rw(16), r.rh(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusXl),
        border: Border.all(color: AppColors.navySoft),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: r.rw(24),
            offset: Offset(0, r.rh(8)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onInfo,
                  behavior: HitTestBehavior.opaque,
                  child: Text.rich(
                    TextSpan(
                      text: shop.name,
                      children: [
                        if (shop.isVerified)
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Padding(
                              padding: EdgeInsets.only(left: r.rw(5)),
                              child: Icon(
                                Icons.verified_rounded,
                                size: r.sp(17),
                                color: AppColors.promoGreen,
                              ),
                            ),
                          ),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(19),
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                      height: 1.2,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ),
              HGapPx(10),
              _RatingPill(shop: shop),
            ],
          ),
          VGapPx(10),
          _ShopMetaLine(
            icon: LucideIcons.mapPin,
            iconColor: AppColors.textSecondary,
            text: location,
            onTap: onDirections,
          ),
          VGapPx(6),
          _ShopMetaLine(
            icon: LucideIcons.clock,
            iconColor: statusColor,
            textColor: statusColor,
            text: statusText,
          ),
          if ((shop.completedOrdersCount ?? 0) > 0) ...[
            VGapPx(6),
            Row(
              children: [
                SizedBox(
                  width: r.rw(24),
                  child: Icon(
                    LucideIcons.package,
                    size: r.sp(14),
                    color: AppColors.textSecondary,
                  ),
                ),
                HGapPx(8),
                Text(
                  '${_formatCount(shop.completedOrdersCount!)} ',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                Text(
                  'orders completed',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
          VGapPx(14),
          Row(
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) HGapPx(8),
                Expanded(child: actions[i]),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Open is green, busy is orange, closed is red with the reopening time.
  (String, Color) _status() {
    if (shop.isBusy) {
      return (
        shop.isOpen == true
            ? 'Busy • high demand • ${shop.hoursRange}'
            : 'Busy • ${shop.reopenLabel}',
        AppColors.warning,
      );
    }
    if (shop.isOpen == true) return (shop.hoursLabel, AppColors.promoGreen);
    return ('Closed • ${shop.reopenLabel}', AppColors.error);
  }

  String _formatCount(int count) {
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(count >= 10000 ? 0 : 1)}k';
    }
    return '$count';
  }
}

/// "★ 4.3 (120)", or a "New" tag for shops without ratings yet.
class _RatingPill extends StatelessWidget {
  const _RatingPill({required this.shop});

  final ShopItem shop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final rating = shop.rating ?? 0;
    final count = shop.reviewCount;
    final hasRating = rating > 0;

    // A new shop gets a soft orange "New" tag; a rated shop its star score.
    if (!hasRating) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: r.rw(10), vertical: r.rh(5)),
        decoration: BoxDecoration(
          color: AppColors.brandOrange.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.brandOrange.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.sparkles,
              size: r.sp(13),
              color: AppColors.brandOrange,
            ),
            HGapPx(4),
            Text(
              'New',
              style: GoogleFonts.figtree(
                fontSize: r.sp(12.5),
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
                color: AppColors.brandOrange,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(10), vertical: r.rh(7)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: r.rw(10),
            offset: Offset(0, r.rh(3)),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: r.sp(17), color: AppColors.warning),
          HGapPx(4),
          Text(
            rating.toStringAsFixed(1),
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          if (count != null && count != '0') ...[
            HGapPx(3),
            Text(
              '($count)',
              style: GoogleFonts.figtree(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShopMetaLine extends StatelessWidget {
  const _ShopMetaLine({
    required this.icon,
    required this.text,
    required this.iconColor,
    this.textColor,
    this.onTap,
  });

  final IconData icon;
  final String text;
  final Color iconColor;
  final Color? textColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    if (text.isEmpty) return const SizedBox.shrink();

    final row = Row(
      children: [
        Container(
          width: r.rw(24),
          height: r.rw(24),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(r.rw(8)),
          ),
          child: Icon(icon, size: r.sp(13), color: iconColor),
        ),
        HGapPx(8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.figtree(
              fontSize: r.sp(12),
              fontWeight: textColor != null ? FontWeight.w600 : FontWeight.w500,
              color: textColor ?? AppColors.textSecondary,
              height: 1.2,
            ),
          ),
        ),
      ],
    );

    if (onTap == null) return row;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: row,
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.navySoft.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r.radiusLg),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: r.rh(10)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: r.sp(20), color: AppColors.navy),
                VGapPx(5),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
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

/// Shown in place of the cover photo when a shop has not uploaded one.
class _NoPhotoBackdrop extends StatelessWidget {
  const _NoPhotoBackdrop({required this.height, required this.topInset});

  final double height;
  final double topInset;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDDE2F6), Color(0xFFEEF0F8)],
        ),
      ),
      padding: EdgeInsets.only(top: topInset + r.rh(24), bottom: r.rh(36)),
      child: Image.asset(
        'assets/images/home/category_shop.png',
        fit: BoxFit.contain,
      ),
    );
  }
}
