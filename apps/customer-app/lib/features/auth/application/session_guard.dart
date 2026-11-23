import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/access_token_lifetime.dart';
import '../../../core/network/api_client.dart';
import '../../../core/routing/routes.dart';
import '../../onboarding/application/onboarding_provider.dart';
import 'auth_provider.dart';

/// Ensures the app has a usable API session before protected mutations.
Future<void> ensureApiSession(WidgetRef ref) async {
  final tokenStorage = ref.read(tokenStorageProvider);
  final accessToken = await tokenStorage.getAccessToken();
  final refreshToken = await tokenStorage.getRefreshToken();
  final hasRefresh = refreshToken != null && refreshToken.isNotEmpty;

  if (!accessTokenNeedsRefresh(accessToken) ||
      (!hasRefresh && accessToken != null && accessToken.isNotEmpty)) {
    return;
  }

  if (!hasRefresh) {
    throw const SessionExpiredException();
  }

  final refreshed = await ref.read(apiClientProvider).refreshSession();
  if (!refreshed) {
    throw const SessionExpiredException();
  }
}

Future<void> handleSessionExpired(
  WidgetRef ref,
  BuildContext context, {
  String message = 'Your session expired. Please sign in again.',
}) async {
  try {
    await ref.read(authRepositoryProvider).logout();
  } catch (_) {
    await ref.read(tokenStorageProvider).clear();
  }
  await ref.read(onboardingProvider.notifier).clearStaleSessionFlags();

  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
  context.go(AppRoutes.welcome);
}

class SessionExpiredException implements Exception {
  const SessionExpiredException();

  @override
  String toString() => 'Your session expired. Please sign in again.';
}
