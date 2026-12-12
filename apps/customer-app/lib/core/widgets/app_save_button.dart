import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';

/// The one heart used to save shops and products: solid red once saved.
/// (The Lucide heart cannot be filled, so the saved state is its own icon.)
class AppSaveButton extends StatelessWidget {
  const AppSaveButton({super.key, required this.saved, required this.onTap});

  final bool saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Semantics(
      button: true,
      label: saved ? 'Remove from favourites' : 'Add to favourites',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: r.rw(28),
          height: r.rw(28),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.16),
                blurRadius: r.rw(8),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              saved ? Icons.favorite_rounded : LucideIcons.heart,
              key: ValueKey(saved),
              size: r.sp(15),
              color: saved ? AppColors.error : AppColors.navy,
            ),
          ),
        ),
      ),
    );
  }
}
