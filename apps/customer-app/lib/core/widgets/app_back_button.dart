import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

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
        CupertinoIcons.back,
        size: r.sp(26),
        color: color ?? AppColors.navy,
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
