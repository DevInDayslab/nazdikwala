import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/marketplace_repository.dart';

const _rules = [
  'Sell only what you own and can legally sell. No weapons, drugs, alcohol, '
      'tobacco, adult items or wildlife products.',
  'Describe items honestly and use your own photos.',
  'Meet in a public place and inspect before paying. Never pay in advance.',
  'Never share an OTP, PIN or bank password with anyone.',
  'Abuse, scams and fake ads get the account removed.',
];

/// Asks once for the marketplace guidelines before a first ad or chat.
/// Returns true when the user may go on.
Future<bool> ensureMarketplaceTerms(BuildContext context, WidgetRef ref) async {
  final repository = ref.read(marketplaceRepositoryProvider);
  try {
    if (await repository.termsAccepted()) return true;
    if (!context.mounted) return false;
    final agreed = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (context) {
        final r = context.r;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(r.rw(20), 0, r.rw(20), r.rw(16)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Community & Marketplace Guidelines',
                  style: AppText.headline(context),
                ),
                VGapPx(12),
                for (final rule in _rules)
                  Padding(
                    padding: EdgeInsets.only(bottom: r.rw(8)),
                    child: Text(
                      '•  $rule',
                      style: AppText.body(
                        context,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                VGapPx(8),
                PrimaryButton(
                  label: 'Agree & Continue',
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (agreed != true) return false;
    await repository.acceptTerms();
    return true;
  } on Exception catch (error) {
    if (context.mounted) showError(context, error);
    return false;
  }
}

void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(error.toString())));
}
