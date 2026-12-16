import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';

/// Quiet centred pill that says what the free plan covers and opens Premium.
class PremiumUpsellPill extends StatelessWidget {
  const PremiumUpsellPill({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(999));

    return Center(
      child: Padding(
        padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(10), r.rw(16), 0),
        child: Material(
          color: AppColors.tile,
          borderRadius: radius,
          child: InkWell(
            key: const Key('premium-upsell-pill'),
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(14),
                vertical: r.rh(8),
              ),
              child: Text.rich(
                TextSpan(
                  text: '$label  ·  ',
                  children: const [
                    TextSpan(
                      text: 'Go Premium',
                      style: TextStyle(
                        color: AppColors.brandOrange,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
