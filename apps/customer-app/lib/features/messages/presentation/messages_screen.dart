import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../application/messages_provider.dart';
import '../data/messages_models.dart';
import 'messages_navigation.dart';
import 'widgets/messages_list_tile.dart';
import 'widgets/messages_search_bar.dart';

class MessagesScreen extends ConsumerStatefulWidget {
  const MessagesScreen({super.key});

  @override
  ConsumerState<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends ConsumerState<MessagesScreen> {
  MessagesNotifier? _notifier;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final notifier = ref.read(messagesProvider.notifier);
      _notifier = notifier;
      await notifier.startInboxWatch();
    });
  }

  @override
  void dispose() {
    final notifier = _notifier;
    if (notifier != null) {
      unawaited(notifier.stopInboxWatch());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final asyncState = ref.watch(messagesProvider);
    final notifier = ref.read(messagesProvider.notifier);

    return asyncState.when(
      skipLoadingOnReload: true,
      loading: () => Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: r.screenPadding.copyWith(top: r.rh(10), bottom: 0),
                child: Row(
                  children: [
                    const AppBackButton(),
                    SizedBox(width: r.headerBackGap),
                    Text(
                      'Messages',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(24),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const Expanded(child: SkeletonListBody()),
            ],
          ),
        ),
      ),
      error: (error, _) => Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Could not load messages',
                  style: GoogleFonts.inter(color: AppColors.textMuted),
                ),
                VGapPx(12),
                TextButton(
                  onPressed: notifier.refresh,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (state) {
        final conversations = state.displayConversations;
        final unreadCount = state.unreadConversationCount;
        final hasSearch = state.searchQuery.trim().isNotEmpty;

        return Scaffold(
          backgroundColor: AppColors.homeBg,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: r.screenPadding.copyWith(top: r.rh(10), bottom: 0),
                  child: Row(
                    children: [
                      const AppBackButton(),
                      SizedBox(width: r.headerBackGap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Messages',
                              style: GoogleFonts.inter(
                                fontSize: r.sp(24),
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                            VGapPx(4),
                            Text(
                              unreadCount > 0
                                  ? '$unreadCount unread conversation${unreadCount == 1 ? '' : 's'}'
                                  : 'Chats with sellers, orders & support',
                              style: GoogleFonts.inter(
                                fontSize: r.sp(13),
                                fontWeight: FontWeight.w400,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (unreadCount > 0)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.rw(10),
                            vertical: r.rh(5),
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.homeNavActive.withValues(
                              alpha: 0.1,
                            ),
                            borderRadius: BorderRadius.circular(r.radiusMd),
                          ),
                          child: Text(
                            '$unreadCount new',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(11),
                              fontWeight: FontWeight.w700,
                              color: AppColors.homeNavActive,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                VGapPx(14),
                Padding(
                  padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                  child: MessagesSearchBar(onChanged: notifier.setSearchQuery),
                ),
                VGapPx(12),
                SizedBox(
                  height: r.rh(36),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                    children: MessagesFilter.values.map((filter) {
                      final selected = state.activeFilter == filter;
                      return Padding(
                        padding: EdgeInsets.only(right: r.rw(8)),
                        child: _FilterChip(
                          label: filter.label,
                          selected: selected,
                          onTap: () => notifier.setFilter(filter),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                VGapPx(12),
                Expanded(
                  child: conversations.isEmpty
                      ? MessagesEmptyState(
                          isSearchResult: hasSearch,
                          filter: state.activeFilter,
                        )
                      : Container(
                          margin: r.screenPadding.copyWith(top: 0, bottom: 0),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(r.radiusLg),
                            border: Border.all(
                              color: AppColors.border.withValues(alpha: 0.7),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: r.rw(10),
                                offset: Offset(0, r.rh(3)),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            itemCount: conversations.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.border.withValues(alpha: 0.55),
                              indent: r.rw(78),
                              endIndent: r.rw(14),
                            ),
                            itemBuilder: (context, index) {
                              final conversation = conversations[index];
                              return MessagesListTile(
                                conversation: conversation,
                                onTap: () => openChat(context, conversation.id),
                              );
                            },
                          ),
                        ),
                ),
                VGapPx(12),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(8),
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.homeNavActive : AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusMd),
            border: Border.all(
              color: selected
                  ? AppColors.homeNavActive
                  : AppColors.border.withValues(alpha: 0.85),
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class MessagesEmptyState extends StatelessWidget {
  const MessagesEmptyState({
    super.key,
    required this.isSearchResult,
    required this.filter,
  });

  final bool isSearchResult;
  final MessagesFilter filter;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final title = isSearchResult
        ? 'No chats match your search'
        : filter == MessagesFilter.all
        ? 'No conversations yet'
        : 'No ${filter.label.toLowerCase()} chats';
    final subtitle = isSearchResult
        ? 'Try a different keyword or clear your search.'
        : 'Messages from sellers, order updates and support will appear here.';

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: r.rw(88),
              height: r.rw(88),
              decoration: BoxDecoration(
                color: AppColors.homeNavActive.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.messagesSquare,
                size: r.sp(36),
                color: AppColors.homeNavActive,
              ),
            ),
            VGapPx(20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(17),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
