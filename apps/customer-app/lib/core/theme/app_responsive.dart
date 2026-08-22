import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Responsive sizing based on screen dimensions.
/// Reference design: 390 x 844.
class AppResponsive {
  AppResponsive(this._context);

  final BuildContext _context;

  static const double _designWidth = 390;
  static const double _designHeight = 844;

  double get width => MediaQuery.sizeOf(_context).width;
  double get height => MediaQuery.sizeOf(_context).height;
  double get shortestSide => MediaQuery.sizeOf(_context).shortestSide;

  /// Fraction of screen width (0.0 – 1.0).
  double w(double fraction) => width * fraction;

  /// Fraction of screen height (0.0 – 1.0).
  double h(double fraction) => height * fraction;

  /// Scales a design-pixel value relative to screen width.
  double rw(double designPixels) => designPixels * (width / _designWidth);

  /// Scales a design-pixel value relative to screen height.
  double rh(double designPixels) => designPixels * (height / _designHeight);

  /// Scales font/icon sizes using the shorter screen dimension.
  double sp(double designPixels) =>
      designPixels * (shortestSide / _designWidth);

  /// Square dimension based on shortest screen side.
  double sq(double fraction) => shortestSide * fraction;

  EdgeInsets paddingSymmetric({
    double horizontalFraction = 0.03075,
    double verticalFraction = 0,
  }) {
    return EdgeInsets.symmetric(
      horizontal: w(horizontalFraction),
      vertical: h(verticalFraction),
    );
  }

  /// Horizontal page gutter used across screens.
  /// Matches the home feed (~12 design px on a 390-wide layout).
  EdgeInsets get screenPadding =>
      EdgeInsets.symmetric(horizontal: w(0.03075));

  /// Same as [screenPadding]. Kept for existing home-feed call sites.
  EdgeInsets get homePadding => screenPadding;

  /// Left inset for headers that include a back button.
  /// Tight so the icon sits near the edge; the tap target provides the rest.
  double get headerLeadingInset => rw(4);

  /// Gap between a header back button and the title.
  double get headerBackGap => rw(8);

  /// Compact back-button tap target used across screen headers.
  Size get backButtonSize => Size(rw(40), rw(40));

  /// Padding for standard screen headers with a leading back button.
  EdgeInsets headerPadding({double top = 8, double bottom = 0}) {
    return EdgeInsets.fromLTRB(
      headerLeadingInset,
      rh(top),
      screenPadding.right,
      rh(bottom),
    );
  }

  double get radiusSm => rw(12);
  double get radiusMd => rw(14);
  double get radiusLg => rw(16);
  double get radiusXl => rw(24);

  double get buttonHeight => rh(54);
  double get iconSm => sp(16);
  double get iconMd => sp(20);
  double get iconLg => sp(28);

  TextStyle get titleLarge => GoogleFonts.inter(
        fontSize: sp(26),
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        height: 1.2,
      );

  TextStyle get titleMedium => GoogleFonts.inter(
        fontSize: sp(22),
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      );

  TextStyle get bodyLarge => GoogleFonts.inter(
        fontSize: sp(15),
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 1.5,
      );

  TextStyle get bodyMedium => GoogleFonts.inter(
        fontSize: sp(14),
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 1.4,
      );

  TextStyle get labelMedium => GoogleFonts.inter(
        fontSize: sp(13),
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      );

  TextStyle get labelSmall => GoogleFonts.inter(
        fontSize: sp(12),
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      );

  TextStyle get buttonText => GoogleFonts.inter(
        fontSize: sp(16),
        fontWeight: FontWeight.w600,
      );
}

extension ResponsiveContext on BuildContext {
  AppResponsive get r => AppResponsive(this);
}

/// Responsive vertical gap.
class VGap extends StatelessWidget {
  const VGap(this.fraction, {super.key});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: context.r.h(fraction));
  }
}

/// Responsive horizontal gap.
class HGap extends StatelessWidget {
  const HGap(this.fraction, {super.key});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: context.r.w(fraction));
  }
}

/// Responsive fixed design-pixel vertical gap.
class VGapPx extends StatelessWidget {
  const VGapPx(this.pixels, {super.key});

  final double pixels;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: context.r.rh(pixels));
  }
}

/// Responsive fixed design-pixel horizontal gap.
class HGapPx extends StatelessWidget {
  const HGapPx(this.pixels, {super.key});

  final double pixels;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: context.r.rw(pixels));
  }
}
