import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../application/messages_provider.dart';
import '../messages_navigation.dart';

class MessagesIconButton extends ConsumerWidget {
  const MessagesIconButton({super.key, this.onDark = false});

  /// On the navy or hero header: a faint glass version of the crown button,
  /// so the two pair up without competing.
  final bool onDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final unreadCount = ref.watch(messagesUnreadBadgeProvider);

    final visualSize = r.rw(34);
    final tapSize = visualSize < 48 ? 48.0 : visualSize;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('messages-icon-button'),
        onTap: () => openMessages(context),
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: SizedBox(
          width: tapSize,
          height: tapSize,
          child: Center(
            child: Container(
              width: visualSize,
              height: visualSize,
              decoration: BoxDecoration(
                color: onDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : AppColors.navySoft,
                borderRadius: BorderRadius.circular(r.radiusMd),
                border: onDark
                    ? Border.all(color: Colors.white.withValues(alpha: 0.28))
                    : null,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Icon(
                    LucideIcons.messageCircle,
                    size: r.sp(19),
                    color: onDark ? Colors.white : AppColors.navy,
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: r.rw(2),
                      top: r.rh(2),
                      child: Container(
                        constraints: BoxConstraints(minWidth: r.rw(16)),
                        height: r.rw(16),
                        padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
                        decoration: BoxDecoration(
                          color: AppColors.brandOrange,
                          borderRadius: BorderRadius.circular(r.rw(999)),
                          border: Border.all(
                            color: AppColors.surface,
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          unreadCount > 9 ? '9+' : '$unreadCount',
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(9),
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1,
                          ),
                        ),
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
