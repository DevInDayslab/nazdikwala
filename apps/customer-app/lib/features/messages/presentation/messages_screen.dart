import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/app_chips.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/skeleton.dart';
import '../application/messages_provider.dart';
import '../data/messages_models.dart';
import 'messages_navigation.dart';
import 'widgets/messages_list_tile.dart';

class MessagesScreen extends ConsumerStatefulWidget {
  const MessagesScreen({super.key});

  @override
  ConsumerState<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends ConsumerState<MessagesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(messagesProvider.notifier).refresh());
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final asyncState = ref.watch(messagesProvider);
    final notifier = ref.read(messagesProvider.notifier);

    final state = asyncState.asData?.value;
    final unread = state?.unreadConversationCount ?? 0;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: r.headerPadding(bottom: 8),
              child: Row(
                children: [
                  const AppBackButton(),
                  SizedBox(width: r.headerBackGap),
                  Expanded(
                    child: Text(
                      'Messages',
                      style: AppText.display(
                        context,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (unread > 0)
                    Text(
                      '$unread unread',
                      style: AppText.label(
                        context,
                        color: AppColors.brandOrange,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: asyncState.when(
                skipLoadingOnReload: true,
                loading: () => const SkeletonListBody(),
                error: (_, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Could not load messages',
                        style: AppText.body(
                          context,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      VGapPx(12),
                      TextButton(
                        onPressed: notifier.refresh,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                data: (state) => _list(context, state, notifier),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(
    BuildContext context,
    MessagesState state,
    MessagesNotifier notifier,
  ) {
    final r = context.r;
    final conversations = state.displayConversations;
    final side = r.screenPadding.copyWith(top: 0, bottom: 0);

    return Column(
      children: [
        VGapPx(8),
        Padding(
          padding: side,
          child: AppSearchBar(
            hintText: 'Search chats, orders, sellers...',
            onChanged: notifier.setSearchQuery,
          ),
        ),
        VGapPx(12),
        AppChips<MessagesFilter>(
          items: [
            for (final filter in MessagesFilter.values) (filter, filter.label),
          ],
          selected: state.activeFilter,
          onSelected: notifier.setFilter,
        ),
        VGapPx(4),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.navy,
            onRefresh: notifier.refresh,
            child: conversations.isEmpty
                ? LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: box.maxHeight,
                        child: MessagesEmptyState(
                          isSearchResult: state.searchQuery.trim().isNotEmpty,
                          filter: state.activeFilter,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: side.copyWith(
                      top: r.rw(8),
                      bottom: MediaQuery.paddingOf(context).bottom + r.rw(16),
                    ),
                    itemCount: conversations.length,
                    separatorBuilder: (_, _) => VGapPx(10),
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
      ],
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
              style: GoogleFonts.figtree(
                fontSize: r.sp(17),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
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
