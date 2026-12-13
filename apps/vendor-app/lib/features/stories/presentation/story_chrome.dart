import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';

/// Back arrow and left-aligned title, as on the other Store pages.
class StoryPageHeader extends StatelessWidget {
  const StoryPageHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Padding(
      padding: r.screenInsets(top: r.rh(8), bottom: r.rh(12)),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(
              LucideIcons.arrowLeft,
              size: r.sp(22),
              color: AppColors.textPrimary,
            ),
          ),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.inter(
                fontSize: r.sp(20),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The orange primary button used across the Store pages.
ButtonStyle storyPrimaryButtonStyle(BuildContext context) =>
    FilledButton.styleFrom(
      backgroundColor: AppColors.brandOrange,
      foregroundColor: Colors.white,
      minimumSize: Size.fromHeight(context.r.buttonHeight),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.r.rw(14)),
      ),
      textStyle: GoogleFonts.inter(
        fontSize: context.r.sp(16),
        fontWeight: FontWeight.w700,
      ),
    );
