import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/messages_provider.dart';
import 'messages_navigation.dart';
import 'widgets/messages_list_tile.dart';
import 'widgets/messages_search_bar.dart';

class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final state = ref.watch(messagesProvider);
    final conversations = state.filteredConversations;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: r.screenPadding.copyWith(
                top: r.rh(8),
                bottom: 0,
              ),
              child: Text(
                'Messages',
                style: GoogleFonts.inter(
                  fontSize: r.sp(28),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            VGapPx(16),
            Padding(
              padding: r.screenPadding.copyWith(top: 0, bottom: 0),
              child: MessagesSearchBar(
                onChanged: ref.read(messagesProvider.notifier).setSearchQuery,
              ),
            ),
            VGapPx(12),
            Expanded(
              child: conversations.isEmpty
                  ? _EmptySearchState()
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
                            blurRadius: r.rw(8),
                            offset: Offset(0, r.rh(2)),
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
                          color: AppColors.border.withValues(alpha: 0.7),
                          indent: r.rw(16),
                          endIndent: r.rw(16),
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
            VGapPx(16),
          ],
        ),
      ),
    );
  }
}

class _EmptySearchState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Text(
          'No chats match your search.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: r.sp(14),
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
