import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_responsive.dart';

/// The app's type scale (design pixels at 390 width). Use these instead of
/// building styles inline.
abstract final class AppText {
  static TextStyle display(BuildContext context, {Color? color}) =>
      _style(context, 24, FontWeight.w800, color ?? AppColors.navy);

  static TextStyle headline(BuildContext context, {Color? color}) =>
      _style(context, 18, FontWeight.w700, color ?? AppColors.navy);

  static TextStyle title(BuildContext context, {Color? color}) =>
      _style(context, 15, FontWeight.w600, color ?? AppColors.navy);

  static TextStyle body(BuildContext context, {Color? color}) => _style(
    context,
    14,
    FontWeight.w400,
    color ?? AppColors.textPrimary,
    height: 1.4,
  );

  static TextStyle label(BuildContext context, {Color? color}) =>
      _style(context, 13, FontWeight.w600, color ?? AppColors.textPrimary);

  static TextStyle caption(BuildContext context, {Color? color}) =>
      _style(context, 12, FontWeight.w500, color ?? AppColors.textSecondary);

  static TextStyle price(BuildContext context, {Color? color}) =>
      _style(context, 16, FontWeight.w700, color ?? AppColors.navy);

  static TextStyle _style(
    BuildContext context,
    double size,
    FontWeight weight,
    Color color, {
    double height = 1.25,
  }) => GoogleFonts.figtree(
    fontSize: context.r.sp(size),
    fontWeight: weight,
    color: color,
    height: height,
  );
}
