import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../routing/app_back.dart';
import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';

class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed, this.color});

  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return IconButton(
      onPressed: onPressed ?? () => popOrGoHome(context),
      tooltip: 'Back',
      icon: Icon(
        LucideIcons.arrowLeft,
        size: r.iconMd,
        color: color ?? AppColors.textPrimary,
      ),
      style: IconButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: r.backButtonSize,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
