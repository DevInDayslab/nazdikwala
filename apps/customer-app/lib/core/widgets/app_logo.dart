import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.sizeFraction = 0.185,
    this.showShadow = true,
  });

  final double sizeFraction;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.sq(sizeFraction);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: r.rw(16),
                  offset: Offset(0, r.rh(4)),
                ),
              ]
            : null,
      ),
      child: Icon(
        Icons.location_on_rounded,
        color: AppColors.brandOrange,
        size: size * 0.55,
      ),
    );
  }
}

class HomeBrandTitle extends StatelessWidget {
  const HomeBrandTitle({
    super.key,
    this.fontSizeDesign = 28,
  });

  final double fontSizeDesign;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: TextStyle(
          fontSize: r.sp(fontSizeDesign),
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          height: 1.1,
        ),
        children: const [
          TextSpan(
            text: 'nazdik',
            style: TextStyle(color: AppColors.brandOrange),
          ),
          TextSpan(
            text: 'wala',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
