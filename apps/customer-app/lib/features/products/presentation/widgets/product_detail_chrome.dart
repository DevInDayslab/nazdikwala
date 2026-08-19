import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/product_models.dart';

class ProductDetailCircleButton extends StatelessWidget {
  const ProductDetailCircleButton({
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
              color: onLightBackground ? AppColors.homeBg : AppColors.surface,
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

class ProductDetailCompactBar extends StatelessWidget {
  const ProductDetailCompactBar({
    super.key,
    required this.product,
    required this.wishlisted,
    required this.visible,
    required this.onBack,
    required this.onToggleWishlist,
    required this.onShare,
    required this.onMore,
  });

  final ProductDetail product;
  final bool wishlisted;
  final bool visible;
  final VoidCallback onBack;
  final VoidCallback onToggleWishlist;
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
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(16),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      VGapPx(2),
                      Text(
                        product.salePrice,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                ProductDetailCircleButton(
                  icon: LucideIcons.heart,
                  filled: wishlisted,
                  onLightBackground: true,
                  onTap: onToggleWishlist,
                ),
                HGapPx(8),
                ProductDetailCircleButton(
                  icon: LucideIcons.share2,
                  onLightBackground: true,
                  onTap: onShare,
                ),
                HGapPx(8),
                ProductDetailCircleButton(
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
