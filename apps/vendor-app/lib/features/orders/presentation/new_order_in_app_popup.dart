import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../domain/vendor_order.dart';

/// Full-width banner shown above the vendor shell when a new pending order arrives.
class NewOrderInAppPopup extends StatelessWidget {
  const NewOrderInAppPopup({
    super.key,
    required this.order,
    required this.onViewOrder,
    required this.onDismiss,
  });

  final VendorOrder order;
  final VoidCallback onViewOrder;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final top = MediaQuery.paddingOf(context).top;

    return Positioned(
      left: r.rw(12),
      right: r.rw(12),
      top: top + r.rh(8),
      child: Material(
        elevation: 12,
        shadowColor: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Container(
          key: const Key('new_order_in_app_popup'),
          padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(14), r.rw(10), r.rh(14)),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.rw(16)),
            border: Border.all(color: AppColors.brandOrange.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: r.rw(44),
                height: r.rw(44),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(r.rw(12)),
                ),
                child: Icon(
                  LucideIcons.bellRing,
                  size: r.sp(22),
                  color: AppColors.brandOrange,
                ),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New order',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: AppColors.brandOrange,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      order.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    VGapPx(2),
                    Text(
                      '${order.itemCount} items · ${order.totalLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    VGapPx(10),
                    FilledButton(
                      key: const Key('new_order_popup_view'),
                      onPressed: onViewOrder,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brandOrange,
                        minimumSize: Size(r.rw(120), r.rh(36)),
                        padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
                      ),
                      child: Text(
                        'View order',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('new_order_popup_dismiss'),
                onPressed: onDismiss,
                icon: Icon(
                  LucideIcons.x,
                  size: r.sp(20),
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
