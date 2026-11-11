import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/customer_avatar.dart';
import '../domain/message_thread.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({
    super.key,
    this.threads = MessageThreadPreviewData.threads,
    this.onThreadTap,
    this.onThreadLongPress,
  });

  final List<MessageThread> threads;
  final ValueChanged<MessageThread>? onThreadTap;
  final ValueChanged<MessageThread>? onThreadLongPress;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _searchController = TextEditingController();
  MessagesInboxFilter _filter = MessagesInboxFilter.all;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MessageThread> get _systemAlerts => widget.threads
      .where((thread) => thread.kind == MessageThreadKind.systemAlert)
      .toList(growable: false);

  List<MessageThread> get _customerChats => widget.threads
      .where((thread) => thread.kind == MessageThreadKind.customerChat)
      .toList(growable: false);

  int get _allCount => widget.threads.length;

  int get _unreadCount => widget.threads
      .where((thread) => thread.isUnread || thread.unreadCount > 0)
      .length;

  int get _alertsCount => _systemAlerts.length;

  List<MessageThread> get _visibleCustomerChats {
    var chats = _customerChats.where((thread) {
      return switch (_filter) {
        MessagesInboxFilter.all => !thread.isArchived,
        MessagesInboxFilter.unread =>
          !thread.isArchived && (thread.isUnread || thread.unreadCount > 0),
        MessagesInboxFilter.alerts => false,
        MessagesInboxFilter.orders =>
          !thread.isArchived && thread.isOrderRelated,
        MessagesInboxFilter.archive => thread.isArchived,
      };
    });

    final query = _query.trim().toLowerCase();
    if (query.isNotEmpty) {
      chats = chats.where((thread) {
        return thread.title.toLowerCase().contains(query) ||
            thread.preview.toLowerCase().contains(query) ||
            (thread.tag?.label.toLowerCase().contains(query) ?? false);
      });
    }

    return chats.toList(growable: false);
  }

  bool get _showSystemAlert {
    if (_filter == MessagesInboxFilter.archive) return false;
    if (_filter == MessagesInboxFilter.orders) return false;
    if (_filter == MessagesInboxFilter.unread) return false;
    if (_systemAlerts.isEmpty) return false;

    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return true;
    final alert = _systemAlerts.first;
    return alert.title.toLowerCase().contains(query) ||
        alert.preview.toLowerCase().contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final chats = _visibleCustomerChats;
    final showAlert = _showSystemAlert;
    final isEmpty = !showAlert && chats.isEmpty;

    return ColoredBox(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: r.screenInsets(top: r.rh(12), bottom: 0),
              child: Text(
                'Customer Chats & Alerts',
                style: GoogleFonts.inter(
                  fontSize: r.sp(24),
                  fontWeight: FontWeight.w800,
                  color: AppColors.vendorDark,
                  height: 1.2,
                ),
              ),
            ),
            VGapPx(14),
            Padding(
              padding: r.screenPadding,
              child: _SearchField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            VGapPx(14),
            Padding(
              padding: r.screenPadding,
              child: _FilterChips(
                filter: _filter,
                allCount: _allCount,
                unreadCount: _unreadCount,
                alertsCount: _alertsCount,
                onChanged: (filter) {
                  setState(() => _filter = filter);
                },
              ),
            ),
            VGapPx(8),
            Expanded(
              child: isEmpty
                  ? const _EmptyMessages()
                  : ListView(
                      padding: r.screenInsets(bottom: r.rh(24)),
                      children: [
                        if (showAlert) ...[
                          _SystemAlertCard(
                            thread: _systemAlerts.first,
                            onTap: widget.onThreadTap == null
                                ? null
                                : () =>
                                      widget.onThreadTap!(_systemAlerts.first),
                          ),
                          VGapPx(8),
                        ],
                        for (final thread in chats) ...[
                          VGapPx(6),
                          _CustomerChatRow(
                            thread: thread,
                            onTap: widget.onThreadTap == null
                                ? null
                                : () => widget.onThreadTap!(thread),
                            onLongPress: widget.onThreadLongPress == null
                                ? null
                                : () => widget.onThreadLongPress!(thread),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return TextField(
      key: const Key('messages_search'),
      controller: controller,
      onChanged: onChanged,
      style: GoogleFonts.inter(
        fontSize: r.sp(14),
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.background,
        hintText: 'Search chats or customers...',
        hintStyle: GoogleFonts.inter(
          fontSize: r.sp(14),
          fontWeight: FontWeight.w400,
          color: AppColors.textMuted,
        ),
        prefixIcon: Icon(
          LucideIcons.search,
          size: r.sp(18),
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
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.filter,
    required this.allCount,
    required this.unreadCount,
    required this.alertsCount,
    required this.onChanged,
  });

  final MessagesInboxFilter filter;
  final int allCount;
  final int unreadCount;
  final int alertsCount;
  final ValueChanged<MessagesInboxFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChip(
            key: const Key('messages_filter_all'),
            label: 'All',
            count: allCount,
            selected: filter == MessagesInboxFilter.all,
            onTap: () => onChanged(MessagesInboxFilter.all),
          ),
          HGapPx(8),
          _FilterChip(
            key: const Key('messages_filter_unread'),
            label: 'Unread',
            count: unreadCount,
            selected: filter == MessagesInboxFilter.unread,
            onTap: () => onChanged(MessagesInboxFilter.unread),
          ),
          HGapPx(8),
          _FilterChip(
            key: const Key('messages_filter_alerts'),
            label: 'Alerts',
            count: alertsCount,
            selected: filter == MessagesInboxFilter.alerts,
            onTap: () => onChanged(MessagesInboxFilter.alerts),
          ),
          HGapPx(8),
          _FilterChip(
            key: const Key('messages_filter_orders'),
            label: 'Orders',
            selected: filter == MessagesInboxFilter.orders,
            onTap: () => onChanged(MessagesInboxFilter.orders),
          ),
          HGapPx(8),
          Material(
            color: filter == MessagesInboxFilter.archive
                ? AppColors.brandOrange.withValues(alpha: 0.12)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(r.rw(12)),
            child: InkWell(
              key: const Key('messages_filter_archive'),
              onTap: () => onChanged(MessagesInboxFilter.archive),
              borderRadius: BorderRadius.circular(r.rw(12)),
              child: Container(
                width: r.rw(40),
                height: r.rw(40),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(r.rw(12)),
                  border: Border.all(
                    color: filter == MessagesInboxFilter.archive
                        ? AppColors.brandOrange
                        : AppColors.border,
                  ),
                ),
                child: Icon(
                  LucideIcons.archive,
                  size: r.sp(16),
                  color: filter == MessagesInboxFilter.archive
                      ? AppColors.brandOrange
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final borderColor = selected ? AppColors.brandOrange : AppColors.border;
    final labelColor = selected
        ? AppColors.brandOrange
        : AppColors.textSecondary;
    final badgeBg = selected ? AppColors.brandOrange : const Color(0xFFE5E7EB);
    final badgeFg = selected ? Colors.white : AppColors.textSecondary;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(r.rw(999)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(999)),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            r.rw(12),
            r.rh(8),
            count == null ? r.rw(12) : r.rw(8),
            r.rh(8),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(999)),
            border: Border.all(color: borderColor, width: 1.4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                  color: labelColor,
                ),
              ),
              if (count != null) ...[
                HGapPx(6),
                Container(
                  constraints: BoxConstraints(minWidth: r.rw(20)),
                  height: r.rw(20),
                  padding: EdgeInsets.symmetric(horizontal: r.rw(5)),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(r.rw(999)),
                  ),
                  child: Text(
                    '$count',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w700,
                      color: badgeFg,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SystemAlertCard extends StatelessWidget {
  const _SystemAlertCard({required this.thread, this.onTap});

  final MessageThread thread;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.vendorDark,
      borderRadius: BorderRadius.circular(r.rw(18)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(18)),
        child: Padding(
          padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(14), r.rw(12), r.rh(14)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: r.rw(44),
                    height: r.rw(44),
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.brandOrange,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      'n',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(20),
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: r.rw(18),
                      height: r.rw(18),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.vendorDark,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        LucideIcons.bell,
                        size: r.sp(10),
                        color: AppColors.vendorDark,
                      ),
                    ),
                  ),
                ],
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      thread.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                        color: AppColors.vendorDarkText,
                        height: 1.25,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      thread.preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w500,
                        color: AppColors.vendorDarkTextMuted,
                        height: 1.3,
                      ),
                    ),
                    VGapPx(10),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.rw(10),
                        vertical: r.rh(7),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(r.rw(8)),
                      ),
                      child: Text(
                        'View Details >',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              HGapPx(6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    thread.timeLabel,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.vendorDarkTextMuted,
                    ),
                  ),
                  VGapPx(10),
                  Icon(
                    LucideIcons.megaphone,
                    size: r.sp(28),
                    color: AppColors.brandOrange.withValues(alpha: 0.85),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerChatRow extends StatelessWidget {
  const _CustomerChatRow({
    required this.thread,
    this.onTap,
    this.onLongPress,
  });

  final MessageThread thread;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final showBadge = thread.unreadCount > 0;
    final badgeColor = thread.isUnread
        ? AppColors.brandOrange
        : const Color(0xFF9CA3AF);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(r.rw(14)),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: r.rh(8)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: r.rw(52),
                height: r.rw(52),
                child: Stack(
                  children: [
                    CustomerAvatar(
                      size: r.rw(48),
                      initials: thread.initials ?? '?',
                      photoUrl: thread.photoUrl,
                      backgroundColor: const Color(0xFFFFE8D9),
                      initialsColor: AppColors.brandOrange,
                      fontSize: r.sp(14),
                    ),
                    Positioned(
                      right: r.rw(2),
                      bottom: r.rw(2),
                      child: Container(
                        width: r.rw(12),
                        height: r.rw(12),
                        decoration: BoxDecoration(
                          color: thread.isOnline
                              ? AppColors.success
                              : const Color(0xFF9CA3AF),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.surface,
                            width: 2,
                          ),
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
                      thread.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                        color: AppColors.vendorDark,
                        height: 1.25,
                      ),
                    ),
                    if (thread.tag != null) ...[
                      VGapPx(2),
                      Text(
                        thread.tag!.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textMuted,
                          height: 1.25,
                        ),
                      ),
                    ],
                    VGapPx(3),
                    Text(
                      thread.preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(13),
                        fontWeight:
                            showBadge ? FontWeight.w700 : FontWeight.w500,
                        color: showBadge
                            ? AppColors.vendorDark
                            : AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              HGapPx(8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    thread.timeLabel,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                      height: 1.2,
                    ),
                  ),
                  if (showBadge) ...[
                    VGapPx(10),
                    Container(
                      constraints: BoxConstraints(minWidth: r.rw(20)),
                      height: r.rw(20),
                      padding: EdgeInsets.symmetric(horizontal: r.rw(5)),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(r.rw(999)),
                      ),
                      child: Text(
                        '${thread.unreadCount}',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyMessages extends StatelessWidget {
  const _EmptyMessages();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'No messages yet',
              style: GoogleFonts.inter(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(6),
            Text(
              'Customer chats and system alerts will show up here.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
