import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../orders/data/orders_models.dart';
import '../../../orders/presentation/widgets/active_orders_widgets.dart';

class HomeActiveOrderPeekBar extends StatelessWidget {
  const HomeActiveOrderPeekBar({
    super.key,
    required this.order,
    required this.onOpen,
    required this.onDismiss,
  });

  final ActiveOrder order;
  final VoidCallback onOpen;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final status = activeOrderStatusMessage(order);
    final headline = order.sellerName;
    final eta = order.etaMinutes;

    return Material(
      key: const Key('home-active-order-peek'),
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        child: Ink(
          padding: EdgeInsets.fromLTRB(
            r.screenPadding.left,
            r.rh(12),
            r.screenPadding.right,
            r.rh(12),
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(
              top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: r.rw(14),
                offset: Offset(0, -r.rh(3)),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            headline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(14),
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          VGapPx(2),
                          Text(
                            status,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(11),
                              fontWeight: FontWeight.w600,
                              color: AppColors.homeNavActive,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (eta != null) ...[
                      HGapPx(8),
                      Text(
                        '$eta min',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                    HGapPx(4),
                    IconButton(
                      key: const Key('home-active-order-peek-dismiss'),
                      onPressed: onDismiss,
                      icon: Icon(
                        Icons.close_rounded,
                        size: r.iconSm,
                        color: AppColors.textMuted,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(
                        minWidth: r.rw(36),
                        minHeight: r.rw(36),
                      ),
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
                VGapPx(10),
                OrderProgressTracker(
                  currentStage: order.currentStage,
                  activityType: order.activityType,
                  needsPreparation: order.isFood,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
