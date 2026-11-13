import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../theme/app_responsive.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.sizeFraction = 0.185,
    this.size,
  });

  final double sizeFraction;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final edge = size ?? r.sq(sizeFraction);

    return Image.asset(
      AppConstants.logoAsset,
      width: edge,
      height: edge,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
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
    final height = r.sp(fontSizeDesign * 1.15);

    return Image.asset(
      AppConstants.homeWordmarkAsset,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}
