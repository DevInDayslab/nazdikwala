import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../profile/data/report_repository.dart';
import '../application/messages_provider.dart';

/// Report / block actions for a chat, required for apps with user-generated
/// content (App Store guideline 1.2). Reports are reviewed by the Gloxal team;
/// blocking removes the conversation immediately and also files a report.
Future<void> showChatSafetySheet(
  BuildContext context,
  WidgetRef ref, {
  required String conversationId,
  required String shopId,
  required String shopName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: const Text('Report this chat'),
            subtitle: const Text('Abusive, fraudulent or inappropriate'),
            onTap: () {
              Navigator.of(sheetContext).pop();
              _pickReportReason(context, ref, shopId: shopId);
            },
          ),
          ListTile(
            leading: const Icon(Icons.block, color: AppColors.error),
            title: Text(
              'Block $shopName',
              style: const TextStyle(color: AppColors.error),
            ),
            subtitle: const Text('Remove this chat and stop all messages'),
            onTap: () {
              Navigator.of(sheetContext).pop();
              _confirmBlock(
                context,
                ref,
                conversationId: conversationId,
                shopName: shopName,
              );
            },
          ),
        ],
      ),
    ),
  );
}

const _reasons = <(String, ShopReportReasonApi)>[
  ('Harassment or abuse', ShopReportReasonApi.harassment),
  ('Fraud or scam', ShopReportReasonApi.fraud),
  ('Inappropriate content', ShopReportReasonApi.other),
];

Future<void> _pickReportReason(
  BuildContext context,
  WidgetRef ref, {
  required String shopId,
}) async {
  final reason = await showModalBottomSheet<ShopReportReasonApi>(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Why are you reporting this chat?',
              style: GoogleFonts.figtree(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
          for (final (label, value) in _reasons)
            ListTile(
              title: Text(label),
              onTap: () => Navigator.of(sheetContext).pop(value),
            ),
        ],
      ),
    ),
  );
  if (reason == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref
        .read(reportRepositoryProvider)
        .createReport(
          reason: reason,
          vendorId: shopId,
          details: 'Reported from chat.',
        );
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Report submitted. Our team will review it within 24 hours.',
        ),
      ),
    );
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not submit report. Try again.')),
    );
  }
}

Future<void> _confirmBlock(
  BuildContext context,
  WidgetRef ref, {
  required String conversationId,
  required String shopName,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Block $shopName?'),
      content: const Text(
        'You will no longer see this chat or receive messages from this shop. '
        'Our team is notified and will review the shop.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Block', style: TextStyle(color: AppColors.error)),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  try {
    await ref.read(messagesProvider.notifier).blockConversation(conversationId);
    messenger.showSnackBar(SnackBar(content: Text('$shopName blocked.')));
    if (router.canPop()) router.pop();
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not block. Try again.')),
    );
  }
}
