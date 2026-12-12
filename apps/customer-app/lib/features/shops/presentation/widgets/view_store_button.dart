import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';

/// Opens the seller's shop profile.
class ViewStoreButton extends StatelessWidget {
  const ViewStoreButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(LucideIcons.store, size: r.sp(14)),
      label: Text(
        'View store',
        style: AppText.label(context, color: AppColors.navy),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.navy,
        side: const BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
        minimumSize: Size(0, r.rw(34)),
      ),
    );
  }
}
