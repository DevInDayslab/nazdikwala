import 'package:flutter/material.dart';

/// Responsive sizing based on screen dimensions.
/// Reference design: 390 x 844.
class AppResponsive {
  AppResponsive(this._context);

  final BuildContext _context;

  static const double _designWidth = 390;
  static const double _designHeight = 844;

  /// Shared horizontal page gutter (~12 design px), matching the home dashboard.
  static const double screenGutterDesignPx = 12;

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

  /// Horizontal page gutter in logical pixels (same as home dashboard).
  double get screenGutter => rw(screenGutterDesignPx);

  EdgeInsets paddingSymmetric({
    double horizontalFraction = screenGutterDesignPx / _designWidth,
    double verticalFraction = 0,
  }) {
    return EdgeInsets.symmetric(
      horizontal: w(horizontalFraction),
      vertical: h(verticalFraction),
    );
  }

  /// Horizontal page gutter used across screens.
  EdgeInsets get screenPadding =>
      EdgeInsets.symmetric(horizontal: screenGutter);

  /// Page inset with the shared horizontal gutter plus optional vertical inset.
  EdgeInsets screenInsets({double top = 0, double bottom = 0}) {
    return EdgeInsets.fromLTRB(screenGutter, top, screenGutter, bottom);
  }

  double get radiusSm => rw(12);
  double get radiusMd => rw(14);
  double get radiusLg => rw(20);
  double get radiusXl => rw(28);

  double get buttonHeight => rh(54);
  double get iconSm => sp(16);
  double get iconMd => sp(20);
  double get iconLg => sp(28);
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
