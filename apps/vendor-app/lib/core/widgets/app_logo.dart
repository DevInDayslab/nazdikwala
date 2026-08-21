import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';

/// Two-tone nazdikwala wordmark: orange "nazdik" + contrasting "wala".
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.fontSize,
    this.walaColor = Colors.white,
  });

  final double? fontSize;
  final Color walaColor;

  @override
  Widget build(BuildContext context) {
    final size = fontSize ?? context.r.sp(22);

    final base = GoogleFonts.inter(
      fontSize: size,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      height: 1,
    );

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(
            text: 'nazdik',
            style: base.copyWith(color: AppColors.brandOrange),
          ),
          TextSpan(
            text: 'wala',
            style: base.copyWith(color: walaColor),
          ),
        ],
      ),
    );
  }
}
