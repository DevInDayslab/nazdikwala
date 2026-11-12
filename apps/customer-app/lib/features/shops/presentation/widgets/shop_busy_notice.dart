import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/copy/shop_operational_copy.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class ShopHighDemandNotice extends StatelessWidget {
  const ShopHighDemandNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: r.rw(12), vertical: r.rh(10)),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(r.radiusMd),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.clock,
            size: r.iconMd,
            color: AppColors.warning,
          ),
          HGapPx(10),
          Expanded(
            child: Text(
              shopBusyCustomerNotice,
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
