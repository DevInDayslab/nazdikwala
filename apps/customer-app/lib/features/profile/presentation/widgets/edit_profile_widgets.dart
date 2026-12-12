import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../home/presentation/widgets/home_card_image.dart';

abstract final class ProfileDateFormat {
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static String longDate(DateTime date) {
    return '${_months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class EditProfileHeader extends StatelessWidget {
  const EditProfileHeader({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.headerPadding(top: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: AppBackButton(onPressed: onBack, color: AppColors.homeNavActive),
      ),
    );
  }
}

class EditProfileTitle extends StatelessWidget {
  const EditProfileTitle({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Edit Profile',
          style: GoogleFonts.figtree(
            fontSize: r.sp(26),
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            height: 1.15,
          ),
        ),
        VGapPx(8),
        Text(
          'Keep your personal information up to date for a better experience.',
          style: GoogleFonts.figtree(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w400,
            color: AppColors.textMuted,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class EditProfileAvatar extends StatelessWidget {
  const EditProfileAvatar({
    super.key,
    required this.avatarUrl,
    this.onChangeAvatar,
    this.isUploading = false,
  });

  final String? avatarUrl;
  final VoidCallback? onChangeAvatar;
  final bool isUploading;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(108);
    final cameraSize = r.rw(32);

    return Column(
      children: [
        SizedBox(
          width: size + r.rw(8),
          height: size + r.rw(8),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: r.rw(4),
                top: r.rw(4),
                child: Container(
                  width: size,
                  height: size,
                  padding: EdgeInsets.all(r.rw(2.5)),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [AppColors.homeNavActive, AppColors.brandOrange],
                    ),
                  ),
                  child: Container(
                    padding: EdgeInsets.all(r.rw(3)),
                    decoration: const BoxDecoration(
                      color: AppColors.homeBg,
                      shape: BoxShape.circle,
                    ),
                    child: HomeCardImage(
                      width: size,
                      height: size,
                      imageColor: AppColors.homeNavActive,
                      placeholderIcon: LucideIcons.user,
                      imageUrl: avatarUrl,
                      borderRadius: BorderRadius.circular(size / 2),
                    ),
                  ),
                ),
              ),
              if (isUploading)
                Positioned(
                  left: r.rw(4),
                  top: r.rw(4),
                  child: Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: r.rw(22),
                      height: r.rw(22),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: 0,
                bottom: r.rh(6),
                child: onChangeAvatar == null
                    ? const SizedBox.shrink()
                    : Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: isUploading ? null : onChangeAvatar,
                          customBorder: const CircleBorder(),
                          child: Ink(
                            width: cameraSize,
                            height: cameraSize,
                            decoration: BoxDecoration(
                              color: AppColors.homeNavActive,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.homeBg,
                                width: r.rw(2),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.homeNavActive.withValues(
                                    alpha: 0.28,
                                  ),
                                  blurRadius: r.rw(8),
                                  offset: Offset(0, r.rh(2)),
                                ),
                              ],
                            ),
                            child: Icon(
                              LucideIcons.camera,
                              size: r.sp(14),
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
        if (onChangeAvatar != null) ...[
          VGapPx(12),
          GestureDetector(
            onTap: isUploading ? null : onChangeAvatar,
            child: Text(
              isUploading ? 'UPLOADING…' : 'CHANGE AVATAR',
              style: GoogleFonts.figtree(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppColors.homeNavActive,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class EditProfileField extends StatelessWidget {
  const EditProfileField({
    super.key,
    required this.label,
    required this.icon,
    this.controller,
    this.value,
    this.hint,
    this.readOnly = false,
    this.showChevron = false,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final TextEditingController? controller;
  final String? value;
  final String? hint;
  final bool readOnly;
  final bool showChevron;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(14));
    final displayValue = value ?? '';
    final isInteractive = onTap != null;
    final showStaticValue = controller == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.figtree(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        VGapPx(8),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isInteractive ? onTap : null,
            borderRadius: radius,
            child: Ink(
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: radius,
              ),
              child: showStaticValue
                  ? _FieldRow(
                      icon: icon,
                      showChevron: showChevron,
                      child: Text(
                        displayValue.isEmpty ? (hint ?? '') : displayValue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w600,
                          color: displayValue.isEmpty
                              ? AppColors.textMuted
                              : AppColors.textPrimary,
                        ),
                      ),
                    )
                  : TextField(
                      controller: controller,
                      readOnly: readOnly,
                      enabled: !readOnly,
                      keyboardType: keyboardType,
                      textCapitalization: textCapitalization,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      cursorColor: AppColors.homeNavActive,
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: Colors.transparent,
                        prefixIcon: Icon(
                          icon,
                          size: r.sp(18),
                          color: AppColors.homeNavActive,
                        ),
                        prefixIconConstraints: BoxConstraints(
                          minWidth: r.rw(44),
                          minHeight: r.rh(48),
                        ),
                        suffixIcon: showChevron
                            ? Icon(
                                LucideIcons.chevronDown,
                                size: r.sp(16),
                                color: AppColors.textMuted,
                              )
                            : null,
                        hintText: hint,
                        hintStyle: GoogleFonts.figtree(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: r.rw(14),
                          vertical: r.rh(14),
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.icon,
    required this.child,
    required this.showChevron,
  });

  final IconData icon;
  final Widget child;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.rw(14), vertical: r.rh(14)),
      child: Row(
        children: [
          Icon(icon, size: r.sp(18), color: AppColors.homeNavActive),
          HGapPx(12),
          Expanded(child: child),
          if (showChevron)
            Icon(
              LucideIcons.chevronDown,
              size: r.sp(16),
              color: AppColors.textMuted,
            ),
        ],
      ),
    );
  }
}

class EditProfileActions extends StatelessWidget {
  const EditProfileActions({
    super.key,
    required this.onSave,
    required this.onDiscard,
    this.isSaving = false,
  });

  final VoidCallback? onSave;
  final VoidCallback onDiscard;
  final bool isSaving;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final height = r.rh(52);
    final radius = BorderRadius.circular(r.rw(999));

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: height,
          child: FilledButton(
            onPressed: isSaving ? null : onSave,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.homeNavActive,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: radius),
            ),
            child: isSaving
                ? SizedBox(
                    width: r.rw(20),
                    height: r.rw(20),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Save Changes',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(15),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
        VGapPx(12),
        SizedBox(
          width: double.infinity,
          height: height,
          child: OutlinedButton(
            onPressed: onDiscard,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: BorderSide(color: AppColors.border.withValues(alpha: 0.95)),
              shape: RoundedRectangleBorder(borderRadius: radius),
            ),
            child: Text(
              'Discard Changes',
              style: GoogleFonts.figtree(
                fontSize: r.sp(15),
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
