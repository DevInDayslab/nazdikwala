import 'package:flutter/material.dart';

import '../theme/app_responsive.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.trailingIcon,
    this.pill = false,
    this.leadingIcon,
    this.outlined = false,
  });

  final String label;
  final IconData? leadingIcon;

  /// White button with a navy outline (secondary choice).
  final bool outlined;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? trailingIcon;
  final bool pill;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      width: double.infinity,
      height: r.buttonHeight,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: outlined ? Colors.white : null,
          foregroundColor: outlined ? const Color(0xFF12184A) : null,
          elevation: outlined ? 0 : null,
          side: outlined
              ? const BorderSide(color: Color(0xFF12184A), width: 1.4)
              : null,
          shape: pill
              ? const StadiumBorder()
              : RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.radiusMd),
                ),
          textStyle: r.buttonText,
        ),
        child: isLoading
            ? SizedBox(
                width: r.sp(22),
                height: r.sp(22),
                child: const CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : trailingIcon == null && leadingIcon == null
            ? Text(label)
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leadingIcon != null) ...[
                    Icon(leadingIcon, size: r.sp(20)),
                    SizedBox(width: r.rw(10)),
                  ],
                  Text(label),
                  if (trailingIcon != null) ...[
                    SizedBox(width: r.rw(8)),
                    Icon(trailingIcon, size: r.sp(18)),
                  ],
                ],
              ),
      ),
    );
  }
}

class SecondaryTextButton extends StatelessWidget {
  const SecondaryTextButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return TextButton(
      onPressed: onPressed,
      child: Text(
        label,
        style: r.bodyMedium.copyWith(fontWeight: FontWeight.w500),
      ),
    );
  }
}
