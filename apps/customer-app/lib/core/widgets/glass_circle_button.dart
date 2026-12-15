import 'dart:ui';

import 'package:flutter/material.dart';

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

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final diameter = r.rw(size);

    return Semantics(
      button: true,
      label: semanticLabel,
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.38),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                  width: 0.8,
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
