import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/media/picked_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import 'profile_photo_crop_screen.dart';

/// Camera / gallery sheet used by onboarding and edit-profile.
Future<File?> pickProfilePhoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.r.radiusXl),
      ),
    ),
    builder: (context) {
      final r = context.r;
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(8), r.rw(8), r.rh(12)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: r.rw(36),
                  height: r.rh(4),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(r.rw(999)),
                  ),
                ),
              ),
              VGapPx(16),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
                child: Text(
                  'Profile photo',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              VGapPx(8),
              ListTile(
                leading: Icon(
                  LucideIcons.camera,
                  color: AppColors.homeNavActive,
                ),
                title: Text(
                  'Take photo',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
              ListTile(
                leading: Icon(
                  LucideIcons.image,
                  color: AppColors.homeNavActive,
                ),
                title: Text(
                  'Choose from gallery',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (!context.mounted || source == null) return null;

  final picked = await ImagePicker().pickImage(
    source: source,
    requestFullMetadata: false,
  );
  if (picked == null) return null;

  final imported = await importPickedImage(picked.path);
  if (!context.mounted) return null;

  final croppedPath = await Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) => ProfilePhotoCropScreen(sourcePath: imported),
    ),
  );
  if (croppedPath == null) return null;
  return File(croppedPath);
}
