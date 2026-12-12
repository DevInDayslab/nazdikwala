import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../orders/data/orders_models.dart';
import '../../../orders/presentation/widgets/active_orders_widgets.dart';

/// The running order, shown where View cart floats. Tap to track it, swipe
/// sideways to hide it.
class HomeActiveOrderPeekBar extends StatelessWidget {
  const HomeActiveOrderPeekBar({
    super.key,
    required this.order,
    required this.onOpen,
  });

  final ActiveOrder order;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final eta = order.etaMinutes;
    final status = [
      activeOrderStatusMessage(order),
      if (eta != null && eta > 0) '$eta min',
    ].join(' · ');

    return Center(
      child: Padding(
        padding: EdgeInsets.fromLTRB(r.rw(40), 0, r.rw(40), r.rh(8)),
        child: Material(
          key: const Key('home-active-order-peek'),
          color: AppColors.navy,
          elevation: 6,
          shadowColor: const Color(0x40121845),
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: EdgeInsets.all(r.rw(6)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: r.rw(18),
                    backgroundColor: AppColors.surface,
                    child: Icon(
                      LucideIcons.shoppingBag,
                      size: r.sp(17),
                      color: AppColors.navy,
                    ),
                  ),
                  HGapPx(10),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.sellerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label(context, color: Colors.white),
                        ),
                        Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption(
                            context,
                            color: const Color(0xCCFFFFFF),
                          ),
                        ),
                      ],
                    ),
                  ),
                  HGapPx(14),
                  CircleAvatar(
                    radius: r.rw(16),
                    backgroundColor: AppColors.homeNavActive,
                    child: Icon(
                      LucideIcons.chevronRight,
                      size: r.sp(18),
                      color: Colors.white,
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
