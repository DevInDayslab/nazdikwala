import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/shops_models.dart';

class ShopDetailHeader extends StatelessWidget {
  const ShopDetailHeader({
    super.key,
    required this.shop,
    required this.isFavorite,
    required this.onFavoriteToggle,
    required this.onBack,
  });

  final ShopItem shop;
  final bool isFavorite;
  final VoidCallback onFavoriteToggle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final coverHeight = r.rh(170);
    final logoSize = r.rw(72);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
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
              top: r.rh(8),
              left: r.rw(16),
              child: _HeaderIconButton(
                icon: LucideIcons.arrowLeft,
                onTap: onBack,
              ),
            ),
            Positioned(
              top: r.rh(8),
              right: r.rw(16),
              child: Row(
                children: [
                  _HeaderIconButton(
                    icon: isFavorite ? LucideIcons.heart : LucideIcons.heart,
                    filled: isFavorite,
                    onTap: onFavoriteToggle,
                  ),
                  HGapPx(8),
                  _HeaderIconButton(
                    icon: LucideIcons.share2,
                    onTap: () {},
                  ),
                ],
              ),
            ),
            Positioned(
              left: r.rw(16),
              bottom: -logoSize / 2,
              child: Container(
                width: logoSize,
                height: logoSize,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(r.radiusLg),
                  border: Border.all(color: AppColors.surface, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: r.rw(10),
                      offset: Offset(0, r.rh(3)),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(r.radiusLg - 2),
                  child: shop.imageUrl != null
                      ? Image.network(
                          shop.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _LogoPlaceholder(shop: shop),
                        )
                      : _LogoPlaceholder(shop: shop),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: logoSize / 2 + r.rh(12)),
        Padding(
          padding: r.screenPadding.copyWith(top: 0, bottom: 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      shop.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(22),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.2,
                      ),
                    ),
                  ),
                  if (shop.isVerified) ...[
                    HGapPx(6),
                    Icon(
                      Icons.verified_rounded,
                      size: r.sp(20),
                      color: AppColors.promoGreen,
                    ),
                  ],
                ],
              ),
              VGapPx(8),
              _ShopMetaRow(shop: shop),
            ],
          ),
        ),
      ],
    );
  }
}

class _LogoPlaceholder extends StatelessWidget {
  const _LogoPlaceholder({required this.shop});

  final ShopItem shop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return ColoredBox(
      color: shop.imageColor,
      child: Icon(
        shop.placeholderIcon,
        size: r.sp(28),
        color: Colors.white.withValues(alpha: 0.9),
      ),
    );
  }
}

class _ShopMetaRow extends StatelessWidget {
  const _ShopMetaRow({required this.shop});

  final ShopItem shop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final parts = <Widget>[];

    if (shop.rating != null) {
      parts.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.star_rounded,
              size: r.sp(14),
              color: AppColors.warning,
            ),
            HGapPx(3),
            Text(
              '${shop.rating!.toStringAsFixed(1)} (${shop.reviewCount ?? '0'})',
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    if (shop.distance != null) {
      if (parts.isNotEmpty) parts.add(_MetaDot(r: r));
      parts.add(
        Text(
          shop.distance!,
          style: GoogleFonts.inter(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    if (shop.isOpen == true && shop.openTill != null) {
      if (parts.isNotEmpty) parts.add(_MetaDot(r: r));
      parts.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: r.rw(6),
              height: r.rw(6),
              decoration: const BoxDecoration(
                color: AppColors.promoGreen,
                shape: BoxShape.circle,
              ),
            ),
            HGapPx(4),
            Flexible(
              child: Text(
                'Open till ${shop.openTill}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w600,
                  color: AppColors.promoGreen,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: r.rw(4),
      runSpacing: r.rh(4),
      crossAxisAlignment: WrapCrossAlignment.center,
      children: parts,
    );
  }
}

class _MetaDot extends StatelessWidget {
  const _MetaDot({required this.r});

  final AppResponsive r;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
      child: Text(
        '·',
        style: GoogleFonts.inter(
          fontSize: r.sp(12),
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: r.rw(36),
          height: r.rw(36),
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: r.rw(8),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: r.sp(16),
            color: filled ? AppColors.error : AppColors.textPrimary,
            fill: filled ? 1.0 : 0.0,
          ),
        ),
      ),
    );
  }
}

class ShopDetailActionButtons extends StatelessWidget {
  const ShopDetailActionButtons({
    super.key,
    this.onChat,
  });

  final VoidCallback? onChat;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: [
          Expanded(
            child: _ActionButton(
              label: 'Call',
              icon: LucideIcons.phone,
              backgroundColor: AppColors.promoGreen,
              foregroundColor: Colors.white,
              onTap: () {},
            ),
          ),
          HGapPx(8),
          Expanded(
            child: _ActionButton(
              label: 'Chat',
              icon: LucideIcons.messageCircle,
              backgroundColor: AppColors.homeNavActive,
              foregroundColor: Colors.white,
              onTap: onChat ?? () {},
            ),
          ),
          HGapPx(8),
          Expanded(
            child: _ActionButton(
              label: 'Directions',
              icon: LucideIcons.navigation,
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textPrimary,
              borderColor: AppColors.border,
              onTap: () {},
            ),
          ),
          HGapPx(8),
          Expanded(
            child: _ActionButton(
              label: 'Products',
              icon: LucideIcons.store,
              backgroundColor: AppColors.brandOrange,
              foregroundColor: Colors.white,
              onTap: () {},
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
    this.borderColor,
  });

  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Ink(
          padding: EdgeInsets.symmetric(vertical: r.rh(12)),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: borderColor != null
                ? Border.all(color: borderColor!)
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: r.sp(18), color: foregroundColor),
              VGapPx(4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(10),
                  fontWeight: FontWeight.w700,
                  color: foregroundColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShopDetailTabBar extends StatelessWidget {
  const ShopDetailTabBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ShopDetailTab selected;
  final ValueChanged<ShopDetailTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: ShopDetailTab.values.map((tab) {
          final isSelected = tab == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelected(tab),
              behavior: HitTestBehavior.opaque,
              child: Column(
                children: [
                  Text(
                    _tabLabel(tab),
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                    ),
                  ),
                  VGapPx(8),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 2,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.homeNavActive
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _tabLabel(ShopDetailTab tab) {
    return switch (tab) {
      ShopDetailTab.about => 'About',
      ShopDetailTab.products => 'Products',
      ShopDetailTab.reviews => 'Reviews',
    };
  }
}
