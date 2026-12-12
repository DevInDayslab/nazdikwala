import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../data/messages_models.dart';
import 'conversation_avatar.dart';

class ChatHeader extends StatelessWidget {
  const ChatHeader({
    super.key,
    required this.conversation,
    required this.onBack,
    this.onCall,
    this.onInfo,
    this.onMore,
    this.onProfileTap,
  });

  /// Opens the peer's profile (the shop page) from the avatar or name.
  final VoidCallback? onProfileTap;

  final Conversation conversation;
  final VoidCallback onBack;
  final VoidCallback? onCall;
  final VoidCallback? onInfo;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(42);
    return Container(
      padding: EdgeInsets.fromLTRB(
        r.headerLeadingInset,
        MediaQuery.paddingOf(context).top + r.rh(8),
        r.rw(10),
        r.rh(14),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navy, AppColors.navy],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(r.radiusXl),
          bottomRight: Radius.circular(r.radiusXl),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.homeNavActive.withValues(alpha: 0.25),
            blurRadius: r.rw(12),
            offset: Offset(0, r.rh(4)),
          ),
        ],
      ),
      child: Row(
        children: [
          AppBackButton(onPressed: onBack, color: Colors.white),
          SizedBox(width: r.headerBackGap),
          Expanded(
            child: Semantics(
              button: onProfileTap != null,
              label: onProfileTap != null ? 'Open shop details' : null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onProfileTap,
                child: Row(
                  children: [
                    ConversationAvatar(
                      conversation: conversation,
                      size: avatarSize,
                      onDarkHeader: true,
                      showOnlineIndicator:
                          conversation.kind == ConversationKind.seller,
                    ),
                    HGapPx(10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            conversation.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(16),
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          if (conversation.presenceLabel.isNotEmpty) ...[
                            VGapPx(3),
                            Text(
                              conversation.presenceLabel,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(11),
                                fontWeight: FontWeight.w500,
                                color: conversation.isOnline
                                    ? const Color(0xFF86EFAC)
                                    : Colors.white.withValues(alpha: 0.75),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (onCall != null)
            _HeaderActionButton(icon: LucideIcons.phone, onTap: onCall!),
          if (onInfo != null) ...[
            HGapPx(8),
            _HeaderActionButton(icon: LucideIcons.info, onTap: onInfo!),
          ],
          if (onMore != null) ...[
            HGapPx(8),
            _HeaderActionButton(icon: LucideIcons.flag, onTap: onMore!),
          ],
        ],
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: r.rw(40),
          height: r.rw(40),
          child: Icon(icon, size: r.sp(18), color: Colors.white),
        ),
      ),
    );
  }
}
