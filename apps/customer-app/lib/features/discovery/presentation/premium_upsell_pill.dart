import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../profile/presentation/premium_gate.dart';

/// Compact card that says what the free plan covers and opens Premium.
class PremiumUpsellPill extends StatelessWidget {
  const PremiumUpsellPill({
    super.key,
    required this.label,
    required this.onTap,
    this.title = 'See more with Premium',
  });

  final String title;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(16));

    return Padding(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(10), r.rw(16), 0),
      child: Material(
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(gradient: premiumGradient),
          child: InkWell(
            key: const Key('premium-upsell-pill'),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.all(r.rw(12)),
              child: Row(
                children: [
                  const PremiumCrown(),
                  SizedBox(width: r.rw(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppText.label(context, color: Colors.white),
                        ),
                        Text(
                          label,
                          style: AppText.caption(
                            context,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: r.rw(8)),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(12),
                      vertical: r.rw(7),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brandOrange,
                      borderRadius: BorderRadius.circular(r.rw(999)),
                    ),
                    child: Text(
                      'Upgrade',
                      style: AppText.caption(context, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
