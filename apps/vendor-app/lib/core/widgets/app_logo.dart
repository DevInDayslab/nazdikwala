import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../theme/app_responsive.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    double? size,
    double? fontSize,
  }) : _size = size ?? fontSize;

  final double? _size;

  @override
  Widget build(BuildContext context) {
    final edge = _size ?? context.r.sp(44);

    return Image.asset(
      AppConstants.logoAsset,
      width: edge,
      height: edge,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}
