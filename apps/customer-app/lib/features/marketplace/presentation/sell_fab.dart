import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../messages/application/messages_provider.dart';
import '../../messages/data/messages_models.dart';
import '../../messages/presentation/messages_navigation.dart';
import 'marketplace_gate.dart';

/// Shown only on the Buy / Sell tab: post an ad and manage your own.
class SellFab extends ConsumerWidget {
  const SellFab({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (context) {
        Widget item(String value, IconData icon, String title, String hint) =>
            ListTile(
              leading: Icon(icon, color: AppColors.navy),
              title: Text(title, style: AppText.title(context)),
              subtitle: Text(
                hint,
                style: AppText.caption(context, color: AppColors.textSecondary),
              ),
              onTap: () => Navigator.of(context).pop(value),
            );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                item(
                  'sell',
                  LucideIcons.circlePlus,
                  'Sell an item',
                  'Post a free ad in your area',
                ),
                item(
                  'ads',
                  LucideIcons.tags,
                  'My ads',
                  'Edit, mark sold or relist',
                ),
                item(
                  'chats',
                  LucideIcons.messageCircle,
                  'Buy & Sell chats',
                  'Talk to buyers and sellers',
                ),
              ],
            ),
          ),
        );
      },
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'sell':
        if (await ensureMarketplaceTerms(context, ref) && context.mounted) {
          await context.push(AppRoutes.postListing);
        }
      case 'ads':
        await context.push(AppRoutes.myAds);
      case 'chats':
        ref.read(messagesProvider.notifier).setFilter(MessagesFilter.buySell);
        openMessages(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      FloatingActionButton.extended(
        heroTag: 'sell-fab',
        backgroundColor: AppColors.brandOrange,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        onPressed: () => _open(context, ref),
        icon: const Icon(LucideIcons.plus),
        label: Text('Sell', style: AppText.title(context, color: Colors.white)),
      );
}
