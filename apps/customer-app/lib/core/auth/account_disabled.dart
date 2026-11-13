import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../network/api_client.dart';
import '../routing/routes.dart';
import '../theme/app_colors.dart';

/// Matches backend `ACCOUNT_DISABLED_APPEAL_EMAIL` until config is centralized.
const accountDisabledAppealEmail = 'appeals@placeholder.nazdikwala.com';

bool isAccountDisabledError(Object error) {
  if (error is! ApiException) return false;
  if (error.code == 'ACCOUNT_DISABLED') return true;
  return error.statusCode == 403 &&
      error.message.toLowerCase().contains('disabled');
}

void navigateToAccountDisabled(BuildContext context, {String? message}) {
  context.go(
    AppRoutes.accountDisabled,
    extra: message,
  );
}

class AccountDisabledScreen extends StatelessWidget {
  const AccountDisabledScreen({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final body = message?.trim().isNotEmpty == true
        ? message!.trim()
        : 'Your account has been disabled by the company due to a policy violation.';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.block, size: 56, color: AppColors.error),
              const SizedBox(height: 20),
              Text(
                'Account disabled',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 16),
              Text(
                body,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              Text(
                'To appeal, email us at:',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => launchUrl(
                  Uri(
                    scheme: 'mailto',
                    path: accountDisabledAppealEmail,
                  ),
                ),
                child: Text(accountDisabledAppealEmail),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
