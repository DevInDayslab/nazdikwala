import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_config.dart';
import 'onboarding_notification_permission.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/location/location_service.dart';
import '../../../core/location/save_chosen_place.dart';
import '../../../core/routing/routes.dart';
import '../../profile/application/profile_provider.dart';
import 'onboarding_provider.dart';

enum OnboardingAdvanceAction {
  promptLocation,
  captureLocation,
  promptNotifications,
  finish,
}

OnboardingAdvanceAction nextOnboardingAdvance({
  required bool hasChosenLocation,
  required bool locationAllowed,
  required bool notificationsAllowed,
}) {
  if (!hasChosenLocation) {
    return locationAllowed
        ? OnboardingAdvanceAction.captureLocation
        : OnboardingAdvanceAction.promptLocation;
  }
  if (!notificationsAllowed) {
    return OnboardingAdvanceAction.promptNotifications;
  }
  return OnboardingAdvanceAction.finish;
}

Future<bool> notificationPermissionAllowed() async {
  return onboardingNotificationPermissionAllowed();
}

Future<void> completeOnboardingSession(
  WidgetRef ref, {
  required bool notificationsEnabled,
}) async {
  await ref.read(onboardingProvider.notifier).completeOnboarding();
  if (AppConfig.useApi) {
    unawaited(
      ref
          .read(profileProvider.notifier)
          .updateNotificationPreferences(
            orderUpdates: true,
            offersAndDeals: true,
            smsAlerts: notificationsEnabled,
          ),
    );
  }
}

/// Skips location / notification prompts when OS permission is already granted.
Future<void> advanceOnboarding(
  BuildContext context,
  WidgetRef ref, {
  bool pushNext = false,
}) async {
  var locationAllowed = false;
  var notificationsAllowed = false;
  try {
    locationAllowed = await ref
        .read(locationServiceProvider)
        .hasUsablePermission();
  } on Object {
    locationAllowed = false;
  }
  try {
    notificationsAllowed = await notificationPermissionAllowed();
  } on Object {
    notificationsAllowed = false;
  }
  if (!context.mounted) return;

  var action = nextOnboardingAdvance(
    hasChosenLocation: ref.read(onboardingProvider).hasUserChosenLocation,
    locationAllowed: locationAllowed,
    notificationsAllowed: notificationsAllowed,
  );

  if (action == OnboardingAdvanceAction.captureLocation) {
    try {
      final suggestion = await captureDevicePlace(ref);
      saveChosenPlace(ref, suggestion);
      action = nextOnboardingAdvance(
        hasChosenLocation: true,
        locationAllowed: true,
        notificationsAllowed: notificationsAllowed,
      );
    } on DeviceLocationException catch (error) {
      if (!context.mounted) return;
      _open(
        context,
        error.failure == DeviceLocationFailure.permissionDenied
            ? AppRoutes.locationDenied
            : AppRoutes.location,
        pushNext: pushNext,
      );
      return;
    } on Object {
      if (!context.mounted) return;
      _open(context, AppRoutes.location, pushNext: pushNext);
      return;
    }
  }

  if (!context.mounted) return;

  switch (action) {
    case OnboardingAdvanceAction.promptLocation:
      _open(context, AppRoutes.location, pushNext: pushNext);
      return;
    case OnboardingAdvanceAction.promptNotifications:
      _open(context, AppRoutes.notifications, pushNext: pushNext);
      return;
    case OnboardingAdvanceAction.finish:
      await completeOnboardingSession(ref, notificationsEnabled: true);
      if (context.mounted) context.go(AppRoutes.home);
      return;
    case OnboardingAdvanceAction.captureLocation:
      return;
  }
}

void _open(BuildContext context, String route, {required bool pushNext}) {
  if (pushNext) {
    context.push(route);
    return;
  }
  context.go(route);
}
