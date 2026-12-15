import 'dart:ui';

import 'package:cupertino_native/cupertino_native.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';

/// A small round control that floats over a photo: the picture shows through a
/// blurred, dark-tinted disc with a thin light rim and a white icon.
class GlassCircleButton extends StatelessWidget {
  const GlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.filled = false,
    this.size = 40,
    this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback onTap;

  /// Only the save button is ever filled; it turns into a red heart.
  final bool filled;
  final double size;
  final String? semanticLabel;

  /// SF Symbol drawn by iOS itself for the icons these buttons use.
  String? get _symbol {
    if (filled) return 'heart.fill';
    if (icon == LucideIcons.heart) return 'heart';
    if (icon == LucideIcons.share2) return 'square.and.arrow.up';
    if (icon == LucideIcons.ellipsisVertical) return 'ellipsis';
    if (icon == CupertinoIcons.back) return 'chevron.left';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final diameter = r.rw(size);

    final symbol = _symbol;
    if (defaultTargetPlatform == TargetPlatform.iOS && symbol != null) {
      // iOS draws the real system glass (Liquid Glass on iOS 26).
      return Semantics(
        button: true,
        label: semanticLabel,
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: CNButton.icon(
            icon: CNSymbol(
              symbol,
              size: r.sp(17),
              color: filled ? AppColors.error : Colors.white,
            ),
            size: diameter,
            style: CNButtonStyle.glass,
            onPressed: onTap,
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      label: semanticLabel,
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // A gradient replaces a plain colour, so the dark tint lives in it.
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      Colors.white.withValues(alpha: 0.14),
                      Colors.black.withValues(alpha: 0.30),
                    ),
                    Colors.black.withValues(alpha: 0.30),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.38),
                  width: 0.9,
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onTap,
                  customBorder: const CircleBorder(),
                  child: Icon(
                    filled ? Icons.favorite_rounded : icon,
                    size: r.sp(17),
                    color: filled ? AppColors.error : Colors.white,
                    shadows: const [
                      Shadow(color: Color(0x66000000), blurRadius: 6),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
