import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/network/api_client.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/messages_formatters.dart';
import '../../data/messages_models.dart';

class ChatMessageList extends StatefulWidget {
  const ChatMessageList({
    super.key,
    required this.messages,
    this.scrollToBottomToken = 0,
  });

  final List<ChatMessage> messages;
  final int scrollToBottomToken;

  @override
  State<ChatMessageList> createState() => _ChatMessageListState();
}

class _ChatMessageListState extends State<ChatMessageList> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void didUpdateWidget(covariant ChatMessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollToBottomToken != widget.scrollToBottomToken ||
        oldWidget.messages.length != widget.messages.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.background,
            AppColors.background.withValues(alpha: 0.96),
          ],
        ),
      ),
      child: ListView.builder(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          r.rw(14),
          r.rh(12),
          r.rw(14),
          r.rh(12),
        ),
        itemCount: widget.messages.length,
        itemBuilder: (context, index) {
          final message = widget.messages[index];
          final previous =
              index > 0 ? widget.messages[index - 1] : null;
          final next = index < widget.messages.length - 1
              ? widget.messages[index + 1]
              : null;
          final showDivider = MessagesFormatters.shouldShowDayDivider(
            widget.messages,
            index,
          );
          final isGroupedWithPrevious =
              MessagesFormatters.isGroupedWithPrevious(previous, message);
          final isGroupedWithNext =
              MessagesFormatters.isGroupedWithNext(message, next);

          return Column(
            children: [
              if (showDivider) ...[
                ChatDayDivider(
                  label: MessagesFormatters.dayDividerLabel(
                    message.timestamp,
                  ),
                ),
                VGapPx(14),
              ],
              ChatMessageBubble(
                message: message,
                isGroupedWithPrevious: isGroupedWithPrevious,
                isGroupedWithNext: isGroupedWithNext,
              ),
              VGapPx(isGroupedWithNext ? 4 : 10),
            ],
          );
        },
      ),
    );
  }
}

class ChatDayDivider extends StatelessWidget {
  const ChatDayDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: r.rw(12),
          vertical: r.rh(5),
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.radiusXl),
          border: Border.all(
            color: AppColors.border.withValues(alpha: 0.75),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: r.rw(6),
              offset: Offset(0, r.rh(1)),
            ),
          ],
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(11),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    this.isGroupedWithPrevious = false,
    this.isGroupedWithNext = false,
  });

  final ChatMessage message;
  final bool isGroupedWithPrevious;
  final bool isGroupedWithNext;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    if (message.sender == MessageSender.system) {
      return _SystemMessageBubble(
        message: message,
        isGroupedWithPrevious: isGroupedWithPrevious,
      );
    }

    final isOutgoing = message.sender == MessageSender.customer;
    final backgroundColor =
        isOutgoing ? AppColors.homeNavActive : AppColors.surface;
    final textColor = isOutgoing ? Colors.white : AppColors.textPrimary;

    final topLeft = r.radiusLg;
    final topRight = r.radiusLg;
    final bottomLeft = isOutgoing
        ? (isGroupedWithNext ? r.rw(10) : r.rw(4))
        : (isGroupedWithNext ? r.rw(10) : r.radiusLg);
    final bottomRight = isOutgoing
        ? (isGroupedWithNext ? r.rw(10) : r.radiusLg)
        : (isGroupedWithNext ? r.rw(10) : r.rw(4));

    return Align(
      alignment: isOutgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: r.w(0.76)),
        child: Column(
          crossAxisAlignment:
              isOutgoing ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isGroupedWithPrevious) ...[
              Text(
                isOutgoing ? 'You' : 'Seller',
                style: GoogleFonts.inter(
                  fontSize: r.sp(10),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              VGapPx(4),
            ],
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: message.mediaUrl == null ? r.rw(14) : r.rw(6),
                vertical: message.mediaUrl == null ? r.rh(10) : r.rh(6),
              ),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(topLeft),
                  topRight: Radius.circular(topRight),
                  bottomLeft: Radius.circular(bottomLeft),
                  bottomRight: Radius.circular(bottomRight),
                ),
                border: isOutgoing
                    ? null
                    : Border.all(
                        color: AppColors.border.withValues(alpha: 0.75),
                      ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: r.rw(8),
                    offset: Offset(0, r.rh(2)),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.mediaUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(r.radiusMd),
                      child: SizedBox(
                        width: r.rw(200),
                        height: r.rh(150),
                        child: _ChatMediaImage(source: message.mediaUrl!),
                      ),
                    ),
                  if (message.text.isNotEmpty)
                    Padding(
                      padding: message.mediaUrl == null
                          ? EdgeInsets.zero
                          : EdgeInsets.fromLTRB(
                              r.rw(8),
                              r.rh(8),
                              r.rw(8),
                              r.rh(2),
                            ),
                      child: Text(
                        message.text,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w400,
                          color: textColor,
                          height: 1.45,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (!isGroupedWithNext) ...[
              VGapPx(4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    MessagesFormatters.bubbleTimeLabel(message.timestamp),
                    style: GoogleFonts.inter(
                      fontSize: r.sp(10),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (isOutgoing) ...[
                    HGapPx(4),
                    _OutgoingMessageReceipt(message: message),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OutgoingMessageReceipt extends StatelessWidget {
  const _OutgoingMessageReceipt({required this.message});

  static const _seenTickColor = Color(0xFF53BDEB);

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final receipt = MessagesFormatters.outgoingReceipt(message);

    final (IconData icon, Color color) = switch (receipt) {
      OutgoingMessageReceipt.sending => (
          LucideIcons.check,
          AppColors.textMuted,
        ),
      OutgoingMessageReceipt.delivered => (
          LucideIcons.checkCheck,
          AppColors.textMuted,
        ),
      OutgoingMessageReceipt.seen => (LucideIcons.checkCheck, _seenTickColor),
    };

    return Icon(icon, size: r.sp(12), color: color);
  }
}

class _SystemMessageBubble extends StatelessWidget {
  const _SystemMessageBubble({
    required this.message,
    required this.isGroupedWithPrevious,
  });

  final ChatMessage message;
  final bool isGroupedWithPrevious;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.only(top: isGroupedWithPrevious ? 0 : r.rh(2)),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: r.w(0.88)),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(12),
              vertical: r.rh(10),
            ),
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(r.radiusMd),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  LucideIcons.bell,
                  size: r.sp(14),
                  color: AppColors.warning,
                ),
                HGapPx(8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.text,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                      VGapPx(4),
                      Text(
                        MessagesFormatters.bubbleTimeLabel(message.timestamp),
                        style: GoogleFonts.inter(
                          fontSize: r.sp(10),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatMediaImage extends ConsumerStatefulWidget {
  const _ChatMediaImage({required this.source});

  final String source;

  @override
  ConsumerState<_ChatMediaImage> createState() => _ChatMediaImageState();
}

class _ChatMediaImageState extends ConsumerState<_ChatMediaImage> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: ref.read(apiClientProvider).getBytes(widget.source),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null) {
          return Image.memory(bytes, fit: BoxFit.cover);
        }
        return ColoredBox(
          color: AppColors.border.withValues(alpha: 0.4),
          child: Icon(
            LucideIcons.image,
            color: AppColors.textMuted,
            size: context.r.sp(24),
          ),
        );
      },
    );
  }
}
