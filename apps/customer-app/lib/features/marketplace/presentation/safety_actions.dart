import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../data/marketplace_repository.dart';
import 'marketplace_gate.dart';

const _reasons = [
  ('fraud', 'Scam or fraud'),
  ('fake_listing', 'Fake or prohibited item'),
  ('harassment', 'Abuse or harassment'),
  ('other', 'Something else'),
];

Future<void> reportToModeration(
  BuildContext context,
  WidgetRef ref, {
  String? listingId,
  String? conversationId,
}) async {
  final reason = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Why are you reporting this?', style: AppText.title(context)),
            for (final (value, label) in _reasons)
              ListTile(
                title: Text(label, style: AppText.body(context)),
                onTap: () => Navigator.of(context).pop(value),
              ),
          ],
        ),
      ),
    ),
  );
  if (reason == null || !context.mounted) return;
  try {
    await ref
        .read(marketplaceRepositoryProvider)
        .report(
          listingId: listingId,
          conversationId: conversationId,
          reason: reason,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Thanks. Our team will review it.')),
    );
  } on Exception catch (error) {
    if (context.mounted) showError(context, error);
  }
}

/// Returns true once the user is blocked.
Future<bool> blockPerson(
  BuildContext context,
  WidgetRef ref, {
  required String userId,
  required String name,
}) async {
  final confirmed = await showAppConfirmSheet(
    context,
    icon: LucideIcons.ban,
    title: 'Block $name?',
    message:
        'Neither of you can message the other, and you will not see each '
        "other's ads. You can unblock from Profile.",
    confirmLabel: 'Block',
  );
  if (!confirmed || !context.mounted) return false;
  try {
    await ref.read(marketplaceRepositoryProvider).block(userId);
    ref.invalidate(listingFeedProvider);
    ref.invalidate(blockedUsersProvider);
    return true;
  } on Exception catch (error) {
    if (context.mounted) showError(context, error);
    return false;
  }
}
