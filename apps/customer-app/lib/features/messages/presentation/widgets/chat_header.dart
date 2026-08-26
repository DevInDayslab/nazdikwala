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
  });

  final Conversation conversation;
  final VoidCallback onBack;
  final VoidCallback? onCall;
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(42);
    final kindColor = conversationKindColor(conversation.kind);

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.headerLeadingInset,
        r.rh(8),
        r.rw(10),
        r.rh(14),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.homeNavActive,
            AppColors.homeNavActive.withValues(alpha: 0.92),
          ],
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
          ConversationAvatar(
            conversation: conversation,
            size: avatarSize,
            onDarkHeader: true,
            showOnlineIndicator: conversation.kind == ConversationKind.seller,
          ),
          HGapPx(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  conversation.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                VGapPx(3),
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.rw(6),
                        vertical: r.rh(2),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(r.radiusSm),
                      ),
                      child: Text(
                        conversationKindLabel(conversation.kind),
                        style: GoogleFonts.inter(
                          fontSize: r.sp(9),
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (conversation.presenceLabel.isNotEmpty) ...[
                      HGapPx(8),
                      Text(
                        conversation.presenceLabel,
                        style: GoogleFonts.inter(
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
              ],
            ),
          ),
          if (onCall != null)
            _HeaderActionButton(
              icon: LucideIcons.phone,
              onTap: onCall!,
            ),
          if (onInfo != null) ...[
            HGapPx(4),
            _HeaderActionButton(
              icon: LucideIcons.info,
              onTap: onInfo!,
            ),
          ] else if (onCall == null)
            Container(
              width: r.rw(8),
              height: r.rw(8),
              decoration: BoxDecoration(
                color: kindColor.withValues(alpha: 0.9),
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
    required this.icon,
    required this.onTap,
  });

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
          width: r.rw(36),
          height: r.rw(36),
          child: Icon(icon, size: r.sp(16), color: Colors.white),
        ),
      ),
    );
  }
}
