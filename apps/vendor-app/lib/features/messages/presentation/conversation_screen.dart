import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/customer_avatar.dart';
import '../../orders/domain/order_details.dart';
import '../../orders/domain/vendor_order.dart';
import '../../orders/presentation/order_details_screen.dart';
import '../domain/message_thread.dart';
import '../domain/vendor_conversation.dart';
import '../application/messages_provider.dart';

class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({
    super.key,
    required this.thread,
    this.initialConversation,
  });

  final MessageThread thread;
  final VendorConversation? initialConversation;

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  late VendorConversation _conversation;
  late final TextEditingController _composer;
  late final ScrollController _scrollController;
  final _focusNode = FocusNode();
  var _canSend = false;
  VendorMessagesNotifier? _notifier;

  @override
  void initState() {
    super.initState();
    _conversation =
        widget.initialConversation ??
        VendorConversationPreviewData.fromThread(widget.thread);
    _composer = TextEditingController();
    _scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _scrollToBottom();
      if (!AppConfig.useApi) return;
      final notifier = ref.read(vendorMessagesProvider.notifier);
      _notifier = notifier;
      await notifier.startLiveChat(widget.thread.id);
      await notifier.markRead(widget.thread.id);
      final live = ref
          .read(vendorMessagesProvider)
          .value
          ?.conversationsById[widget.thread.id];
      if (live != null && mounted) {
        setState(() => _conversation = live);
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      }
    });
  }

  @override
  void dispose() {
    final notifier = _notifier;
    if (notifier != null) {
      unawaited(notifier.stopLiveChat());
    }
    _composer.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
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

  void _send(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return;

    if (AppConfig.useApi) {
      _composer.clear();
      setState(() => _canSend = false);
      ref
          .read(vendorMessagesProvider.notifier)
          .sendMessage(widget.thread.id, text)
          .then((_) {
        if (!mounted) return;
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
        _focusNode.requestFocus();
      }).catchError((error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send message: $error')),
        );
      });
      return;
    }

    final now = TimeOfDay.now();
    final hour = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    final timeLabel = '$hour:$minute $period';

    setState(() {
      _conversation = _conversation.copyWith(
        messages: [
          ..._conversation.messages,
          VendorChatMessage(
            id: 'local-${DateTime.now().millisecondsSinceEpoch}',
            sender: VendorChatSender.vendor,
            text: text,
            timeLabel: timeLabel,
            isRead: false,
          ),
        ],
      );
      _composer.clear();
      _canSend = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    _focusNode.requestFocus();
  }

  Future<void> _callCustomer() async {
    final phone = _conversation.phoneE164;
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phone number not available')),
      );
      return;
    }
    final uri = Uri(scheme: 'tel', path: phone);
    await launchUrl(uri);
  }

  void _openOrder() {
    final orderContext = _conversation.order;
    if (orderContext == null) return;

    final matching = [
      ...VendorOrderPreviewData.pending,
      ...VendorOrderPreviewData.active,
      ...VendorOrderPreviewData.completed,
    ].where((order) => order.orderNumber == orderContext.orderNumber);

    final details = matching.isNotEmpty
        ? OrderDetails.forListOrder(matching.first)
        : OrderDetails.forListOrder(
            VendorOrder(
              orderNumber: orderContext.orderNumber,
              customerName: _conversation.customerName,
              customerPhotoUrl: _conversation.photoUrl,
              itemCount: orderContext.itemCount,
              totalLabel: orderContext.totalLabel,
              status: VendorListOrderStatus.preparing,
              deliveryType: VendorOrderDeliveryType.delivery,
            ),
          );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrderDetailsScreen(details: details),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(vendorMessagesProvider, (previous, next) {
      final live =
          next.value?.conversationsById[widget.thread.id];
      if (live == null || !mounted) return;
      final prevCount = previous
              ?.value
              ?.conversationsById[widget.thread.id]
              ?.messages
              .length ??
          _conversation.messages.length;
      if (live.messages.length != _conversation.messages.length ||
          live.messages.length != prevCount) {
        setState(() => _conversation = live);
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      }
    });

    final r = context.r;
    final firstName = _conversation.firstName;

    final liveThread = ref.watch(vendorMessagesProvider).value?.threads
            .where((thread) => thread.id == widget.thread.id)
            .firstOrNull ??
        widget.thread;
    final headerSubtitle = _conversation.order != null
        ? _conversation.headerSubtitle
        : (liveThread.isOnline ? 'Online' : 'Offline');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              _ConversationHeader(
                conversation: _conversation,
                subtitle: headerSubtitle,
                isOnline: liveThread.isOnline,
                onBack: () => Navigator.of(context).maybePop(),
                onCall: _callCustomer,
              ),
              if (_conversation.order != null)
                Padding(
                  padding: r.screenInsets(top: r.rh(10), bottom: 0),
                  child: _OrderContextCard(
                    order: _conversation.order!,
                    onView: _openOrder,
                  ),
                ),
              Expanded(
                child: ListView(
                  controller: _scrollController,
                  padding: r.screenInsets(top: r.rh(16), bottom: r.rh(12)),
                  children: [
                    const _DayDivider(label: 'Today'),
                    VGapPx(16),
                    for (final message in _conversation.messages) ...[
                      if (message.sender == VendorChatSender.system)
                        _SystemNotice(text: message.text)
                      else
                        _ChatBubble(message: message),
                      VGapPx(12),
                    ],
                  ],
                ),
              ),
              _QuickReplies(
                replies: _conversation.quickReplies,
                onSelected: _send,
              ),
              _ComposerBar(
                controller: _composer,
                focusNode: _focusNode,
                canSend: _canSend,
                placeholder: 'Message $firstName',
                onChanged: (value) {
                  final canSend = value.trim().isNotEmpty;
                  if (canSend != _canSend) {
                    setState(() => _canSend = canSend);
                  }
                },
                onSend: () => _send(_composer.text),
                onAttach: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Attachments coming soon')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConversationHeader extends StatelessWidget {
  const _ConversationHeader({
    required this.conversation,
    required this.subtitle,
    required this.isOnline,
    required this.onBack,
    required this.onCall,
  });

  final VendorConversation conversation;
  final String subtitle;
  final bool isOnline;
  final VoidCallback onBack;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(6), r.rw(12), r.rh(10)),
      color: AppColors.surface,
      child: Row(
        children: [
          IconButton(
            key: const Key('conversation_back'),
            onPressed: onBack,
            icon: Icon(
              LucideIcons.arrowLeft,
              size: r.sp(22),
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(
            width: r.rw(40),
            height: r.rw(40),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CustomerAvatar(
                  size: r.rw(40),
                  initials: conversation.initials,
                  photoUrl: conversation.photoUrl,
                  backgroundColor: AppColors.vendorDark,
                  initialsColor: Colors.white,
                  fontSize: r.sp(13),
                ),
                if (conversation.order == null)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: r.rw(10),
                      height: r.rw(10),
                      decoration: BoxDecoration(
                        color: isOnline
                            ? AppColors.success
                            : const Color(0xFF9CA3AF),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surface, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          HGapPx(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  conversation.customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                VGapPx(2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: isOnline && conversation.order == null
                        ? AppColors.success
                        : AppColors.textSecondary,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('conversation_call'),
            onPressed: onCall,
            tooltip: 'Call',
            icon: Icon(
              LucideIcons.phone,
              size: r.sp(20),
              color: AppColors.brandOrange,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderContextCard extends StatelessWidget {
  const _OrderContextCard({required this.order, required this.onView});

  final VendorConversationOrderContext order;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.surface,
      elevation: 0,
      borderRadius: BorderRadius.circular(r.rw(14)),
      child: InkWell(
        key: const Key('conversation_order_card'),
        onTap: onView,
        borderRadius: BorderRadius.circular(r.rw(14)),
        child: Container(
          padding: r.screenInsets(top: r.rh(12), bottom: r.rh(12)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(14)),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.vendorDark.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: r.rw(42),
                height: r.rw(42),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(r.rw(10)),
                ),
                child: Icon(
                  LucideIcons.shoppingBag,
                  size: r.sp(18),
                  color: AppColors.textSecondary,
                ),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.titleLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(13.5),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    VGapPx(3),
                    Text(
                      order.metaLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12.5),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'View',
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandOrange,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayDivider extends StatelessWidget {
  const _DayDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: r.rw(12), vertical: r.rh(5)),
        decoration: BoxDecoration(
          color: const Color(0xFFE8EAEE),
          borderRadius: BorderRadius.circular(r.rw(999)),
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

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message});

  final VendorChatMessage message;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isVendor = message.sender == VendorChatSender.vendor;

    return Align(
      alignment: isVendor ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: r.rw(280)),
        child: Column(
          crossAxisAlignment: isVendor
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(14),
                vertical: r.rh(12),
              ),
              decoration: BoxDecoration(
                color: isVendor ? AppColors.vendorDark : AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(r.rw(16)),
                  topRight: Radius.circular(r.rw(16)),
                  bottomLeft: Radius.circular(isVendor ? r.rw(16) : r.rw(4)),
                  bottomRight: Radius.circular(isVendor ? r.rw(4) : r.rw(16)),
                ),
                border: isVendor ? null : Border.all(color: AppColors.border),
              ),
              child: Text(
                message.text,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w500,
                  color: isVendor ? Colors.white : AppColors.textPrimary,
                  height: 1.4,
                ),
              ),
            ),
            VGapPx(4),
            Text(
              isVendor && message.isRead
                  ? '${message.timeLabel} · Read'
                  : message.timeLabel,
              style: GoogleFonts.inter(
                fontSize: r.sp(11),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SystemNotice extends StatelessWidget {
  const _SystemNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: r.screenInsets(top: r.rh(12), bottom: r.rh(12)),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1E8),
        borderRadius: BorderRadius.circular(r.rw(12)),
        border: Border.all(
          color: AppColors.brandOrange.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.triangleAlert,
            size: r.sp(16),
            color: AppColors.brandOrange,
          ),
          HGapPx(8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: r.sp(12.5),
                fontWeight: FontWeight.w600,
                color: AppColors.vendorDark,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickReplies extends StatelessWidget {
  const _QuickReplies({required this.replies, required this.onSelected});

  final List<String> replies;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    if (replies.isEmpty) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: r.screenInsets(bottom: r.rh(8)),
      child: Row(
        children: [
          for (var index = 0; index < replies.length; index++) ...[
            if (index > 0) HGapPx(8),
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(r.rw(999)),
              child: InkWell(
                key: Key('conversation_quick_reply_$index'),
                onTap: () => onSelected(replies[index]),
                borderRadius: BorderRadius.circular(r.rw(999)),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(14),
                    vertical: r.rh(10),
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(r.rw(999)),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    replies[index],
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w600,
                      color: AppColors.vendorDark,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ComposerBar extends StatelessWidget {
  const _ComposerBar({
    required this.controller,
    required this.focusNode,
    required this.canSend,
    required this.placeholder,
    required this.onChanged,
    required this.onSend,
    required this.onAttach,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool canSend;
  final String placeholder;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onAttach;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: r.screenInsets(top: r.rh(8), bottom: r.rh(10)),
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Material(
              color: const Color(0xFFF3F4F6),
              shape: const CircleBorder(),
              child: InkWell(
                key: const Key('conversation_attach'),
                customBorder: const CircleBorder(),
                onTap: onAttach,
                child: SizedBox(
                  width: r.rw(40),
                  height: r.rw(40),
                  child: Icon(
                    LucideIcons.plus,
                    size: r.sp(20),
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            HGapPx(8),
            Expanded(
              child: TextField(
                key: const Key('conversation_composer'),
                controller: controller,
                focusNode: focusNode,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                onChanged: onChanged,
                onSubmitted: (_) {
                  if (canSend) onSend();
                },
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.background,
                  hintText: placeholder,
                  hintStyle: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: r.rw(14),
                    vertical: r.rh(12),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(r.rw(999)),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            HGapPx(8),
            Material(
              color: canSend
                  ? AppColors.brandOrange
                  : AppColors.brandOrange.withValues(alpha: 0.45),
              shape: const CircleBorder(),
              child: InkWell(
                key: const Key('conversation_send'),
                customBorder: const CircleBorder(),
                onTap: canSend ? onSend : null,
                child: SizedBox(
                  width: r.rw(44),
                  height: r.rw(44),
                  child: Icon(
                    LucideIcons.arrowUp,
                    size: r.sp(20),
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
