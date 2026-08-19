import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/shops_models.dart';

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

    return Stack(
      children: [
        HomeCardImage(
          width: double.infinity,
          height: coverHeight,
          imageColor: shop.imageColor,
          placeholderIcon: shop.placeholderIcon,
          imageUrl: shop.coverImageUrl ?? shop.imageUrl,
          borderRadius: BorderRadius.zero,
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: topInset + r.rh(88),
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99000000), Colors.transparent],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Color(0x66000000),
                  Color(0xCC000000),
                ],
                stops: [0, 0.42, 1],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(16),
                r.rh(56),
                r.rw(16),
                r.rh(40),
              ),
              child: _ShopBannerOverlay(shop: shop),
            ),
          ),
        ),
        Positioned(
          top: topInset + r.rh(8),
          left: r.rw(16),
          right: r.rw(16),
          child: Row(
            children: [
              ShopDetailGlassButton(icon: LucideIcons.arrowLeft, onTap: onBack),
              const Spacer(),
              ShopDetailGlassButton(
                icon: LucideIcons.heart,
                filled: isFavorite,
                onTap: onFavoriteToggle,
              ),
              HGapPx(8),
              ShopDetailGlassButton(icon: LucideIcons.share2, onTap: onShare),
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
          style: GoogleFonts.inter(
            fontSize: r.sp(shop.offer != null ? 16 : 18),
            fontWeight: FontWeight.w800,
            color: Colors.white,
            height: 1.2,
            shadows: const [
              Shadow(color: Color(0x66000000), blurRadius: 8),
            ],
          ),
        ),
        VGapPx(4),
        Text(
          statusText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w700,
            color: isOpen ? const Color(0xFF4ADE80) : const Color(0xFFF87171),
            height: 1.2,
            shadows: const [
              Shadow(color: Color(0x66000000), blurRadius: 6),
            ],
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
    final r = context.r;

    return SizedBox(
      width: r.rw(38),
      height: r.rw(38),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Ink(
            decoration: BoxDecoration(
              color: onLightBackground
                  ? AppColors.homeBg
                  : AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.8),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: r.rw(8),
                  offset: Offset(0, r.rh(2)),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: r.sp(16),
              color: filled ? AppColors.error : AppColors.homeNavy,
              fill: filled ? 1 : 0,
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
              r.rw(8),
              topInset + r.rh(6),
              r.rw(12),
              r.rh(10),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: onBack,
                  icon: Icon(
                    LucideIcons.arrowLeft,
                    size: r.iconMd,
                    color: AppColors.textPrimary,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        shop.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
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
                  icon: LucideIcons.share2,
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

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(8), vertical: r.rh(3)),
      decoration: BoxDecoration(
        color: isOpen
            ? AppColors.promoGreen.withValues(alpha: 0.12)
            : AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(r.radiusXl),
      ),
      child: Text(
        isOpen
            ? (shop.openTill != null
                  ? 'Open till ${shop.openTill}'
                  : shop.statusLabel)
            : shop.reopenLabel,
        style: GoogleFonts.inter(
          fontSize: r.sp(10),
          fontWeight: FontWeight.w700,
          color: isOpen ? AppColors.promoGreen : AppColors.error,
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
    required this.onCall,
    required this.onChat,
    required this.onDirections,
    this.onBook,
  });

  final ShopItem shop;
  final VoidCallback onInfo;
  final VoidCallback onCall;
  final VoidCallback onChat;
  final VoidCallback onDirections;
  final VoidCallback? onBook;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(16), r.rw(12), r.rh(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusXl),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: r.rw(18),
            offset: Offset(0, r.rh(6)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onInfo,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              shop.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: r.sp(18),
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                height: 1.15,
                              ),
                            ),
                          ),
                          if (shop.isVerified) ...[
                            HGapPx(4),
                            Icon(
                              Icons.verified_rounded,
                              size: r.sp(16),
                              color: AppColors.promoGreen,
                            ),
                          ],
                          HGapPx(4),
                          Icon(
                            LucideIcons.info,
                            size: r.sp(14),
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                      if (shop.nazdikwalaId != null) ...[
                        VGapPx(2),
                        Text(
                          shop.nazdikwalaId!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(11),
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                            height: 1.2,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              HGapPx(8),
              if (onBook != null) ...[
                _SquareAction(icon: LucideIcons.calendar, onTap: onBook!),
                HGapPx(8),
              ],
              _SquareAction(icon: LucideIcons.messageCircle, onTap: onChat),
              HGapPx(8),
              _SquareAction(icon: LucideIcons.phone, onTap: onCall),
            ],
          ),
          VGapPx(8),
          _ShopMetaLine(
            icon: LucideIcons.navigation,
            iconColor: AppColors.homeNavActive,
            text: [
              if (shop.distance != null) shop.distance,
              if (shop.locality != null) shop.locality,
            ].join('  •  '),
            onTap: onDirections,
          ),
          VGapPx(6),
          _ShopMetaLine(
            icon: LucideIcons.clock,
            iconColor: shop.isOpen == true
                ? AppColors.promoGreen
                : AppColors.error,
            textColor: shop.isOpen == true
                ? AppColors.promoGreen
                : AppColors.error,
            text: shop.hoursLabel,
          ),
          VGapPx(12),
          Container(
            padding: EdgeInsets.symmetric(vertical: r.rh(10)),
            decoration: BoxDecoration(
              color: AppColors.homeBg,
              borderRadius: BorderRadius.circular(r.radiusMd),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _MetaCell(
                    icon: LucideIcons.package,
                    label: shop.completedOrdersCount != null
                        ? _formatCount(shop.completedOrdersCount!)
                        : (shop.category ?? 'Local shop'),
                    subtitle: shop.completedOrdersCount != null
                        ? 'orders completed'
                        : 'category',
                  ),
                ),
                Container(width: 1, height: r.rh(28), color: AppColors.border),
                Expanded(
                  child: _MetaCell(
                    icon: Icons.star_rounded,
                    iconColor: AppColors.warning,
                    label: shop.rating != null
                        ? shop.rating!.toStringAsFixed(1)
                        : '—',
                    subtitle: '(${shop.reviewCount ?? '0'}) ratings',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(count >= 10000 ? 0 : 1)}k';
    }
    return '$count';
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
        Icon(icon, size: r.sp(14), color: iconColor),
        HGapPx(6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w500,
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

class _SquareAction extends StatelessWidget {
  const _SquareAction({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Ink(
          width: r.rw(40),
          height: r.rw(40),
          decoration: BoxDecoration(
            color: AppColors.homeBg,
            borderRadius: BorderRadius.circular(r.radiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, size: r.sp(16), color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _MetaCell extends StatelessWidget {
  const _MetaCell({
    required this.icon,
    required this.label,
    required this.subtitle,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
      child: Row(
        children: [
          Icon(
            icon,
            size: r.sp(16),
            color: iconColor ?? AppColors.homeNavActive,
          ),
          HGapPx(8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(10),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ShopDetailFulfillmentToggle extends StatelessWidget {
  const ShopDetailFulfillmentToggle({
    super.key,
    required this.shop,
    required this.selected,
    required this.onSelected,
  });

  final ShopItem shop;
  final ShopFulfillmentMode selected;
  final ValueChanged<ShopFulfillmentMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final modes = [
      ShopFulfillmentMode.visit,
      if (shop.supportsDelivery) ShopFulfillmentMode.delivery,
    ];

    if (modes.length == 1) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: EdgeInsets.all(r.rw(4)),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF0F4),
        borderRadius: BorderRadius.circular(r.radiusXl),
      ),
      child: Row(
        children: modes.map((mode) {
          final isSelected = mode == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelected(mode),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(
                  vertical: r.rh(12),
                  horizontal: r.rw(10),
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(r.radiusXl - 4),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: r.rw(8),
                            offset: Offset(0, r.rh(2)),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  children: [
                    Text(
                      mode == ShopFulfillmentMode.visit ? 'Visit' : 'Delivery',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    VGapPx(4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: r.rw(6),
                          height: r.rw(6),
                          decoration: BoxDecoration(
                            color: shop.isOpen == true
                                ? AppColors.promoGreen
                                : AppColors.error,
                            shape: BoxShape.circle,
                          ),
                        ),
                        HGapPx(5),
                        Flexible(
                          child: Text(
                            shop.statusLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(11),
                              fontWeight: FontWeight.w600,
                              color: shop.isOpen == true
                                  ? AppColors.promoGreen
                                  : AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
