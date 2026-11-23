import 'package:flutter/material.dart';

abstract final class AppColors {
  // Brand accent — Gloxal orange for active states, CTAs, progress.
  static const brandOrange = Color(0xFFFF6A2B);
  static const primary = brandOrange;

  static const splashBg = Color(0xFF323896);
  static const splashCircle = Color(0xFF4A52B8);

  // Vendor chrome — navy-led surfaces and primary actions (Next, headers).
  static const vendorDark = Color(0xFF0E1C36);
  static const vendorDarkCard = Color(0xFF252B50);
  static const vendorDarkText = Color(0xFFFFFFFF);
  static const vendorDarkTextMuted = Color(0xFF8B93A7);

  // Surfaces
  static const background = Color(0xFFF5F6FA);
  static const surface = Color(0xFFFFFFFF);

  // Text (light surfaces)
  static const textPrimary = Color(0xFF1A1A2E);
  static const textSecondary = Color(0xFF6B7280);
  static const textMuted = Color(0xFF9CA3AF);

  // Borders / inputs
  static const border = Color(0xFFE5E7EB);
  static const inputBorder = Color(0xFFE5E7EB);

  // Semantic
  static const success = Color(0xFF16A34A);
  static const successBg = Color(0xFFECFDF5);
  static const warning = Color(0xFFD97706);
  static const warningBg = Color(0xFFFFF7ED);
  static const error = Color(0xFFDC2626);
  static const errorBg = Color(0xFFFEF2F2);
  static const info = Color(0xFF2563EB);
  static const infoBg = Color(0xFFEFF6FF);

  // Dashboard status chips
  static const pending = brandOrange;
  static const pendingBg = Color(0xFFFFF1E8);
  static const preparing = info;
  static const preparingBg = infoBg;
  static const delivered = success;
  static const deliveredBg = successBg;
}
