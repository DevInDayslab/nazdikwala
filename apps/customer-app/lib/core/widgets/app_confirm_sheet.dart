import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';
import '../theme/app_text.dart';

/// The app's confirmation for a destructive action. Returns true on confirm.
Future<bool> showAppConfirmSheet(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.r.radiusXl),
      ),
    ),
    builder: (context) {
      final r = context.r;
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.radiusLg),
      );
      final size = Size(0, r.rw(48));

      return SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(r.rw(20), r.rw(10), r.rw(20), r.rw(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: r.rw(36),
                height: r.rw(4),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(r.rw(4)),
                ),
              ),
              VGapPx(20),
              Container(
                width: r.rw(56),
                height: r.rw(56),
                decoration: const BoxDecoration(
                  color: AppColors.errorBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: r.rw(24), color: AppColors.error),
              ),
              VGapPx(14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppText.headline(context),
              ),
              VGapPx(6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.body(context, color: AppColors.textSecondary),
              ),
              VGapPx(20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navy,
                        side: const BorderSide(color: AppColors.border),
                        minimumSize: size,
                        shape: shape,
                        textStyle: AppText.title(context),
                      ),
                      child: Text(cancelLabel),
                    ),
                  ),
                  HGapPx(12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                        minimumSize: size,
                        shape: shape,
                        textStyle: AppText.title(context),
                      ),
                      child: Text(confirmLabel),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}
