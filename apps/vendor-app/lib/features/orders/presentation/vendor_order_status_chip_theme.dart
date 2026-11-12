import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/vendor_order.dart';

typedef VendorOrderChipColors = ({Color accent, Color background});

VendorOrderChipColors vendorOrderStatusChipColors(
  VendorOrderStatusChipStyle style,
) {
  return switch (style) {
    VendorOrderStatusChipStyle.pending => (
      accent: AppColors.pending,
      background: AppColors.pendingBg,
    ),
    VendorOrderStatusChipStyle.preparing => (
      accent: AppColors.vendorDark,
      background: const Color(0xFFEEF1F7),
    ),
    VendorOrderStatusChipStyle.outForDelivery => (
      accent: AppColors.delivered,
      background: AppColors.deliveredBg,
    ),
    VendorOrderStatusChipStyle.delivered => (
      accent: AppColors.delivered,
      background: AppColors.deliveredBg,
    ),
    VendorOrderStatusChipStyle.awaitingPayment => (
      accent: AppColors.pending,
      background: AppColors.pendingBg,
    ),
    VendorOrderStatusChipStyle.confirmPayment => (
      accent: AppColors.brandOrange,
      background: AppColors.pendingBg,
    ),
    VendorOrderStatusChipStyle.readyForPickup => (
      accent: AppColors.preparing,
      background: AppColors.preparingBg,
    ),
    VendorOrderStatusChipStyle.accepted => (
      accent: AppColors.vendorDark,
      background: const Color(0xFFEEF1F7),
    ),
    VendorOrderStatusChipStyle.terminal => (
      accent: AppColors.textSecondary,
      background: const Color(0xFFF3F4F6),
    ),
  };
}
