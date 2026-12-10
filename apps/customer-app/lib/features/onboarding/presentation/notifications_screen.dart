import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/onboarding_widgets.dart';
import '../../../core/widgets/primary_button.dart';
import '../application/onboarding_notification_permission.dart';
import '../application/onboarding_permissions.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  var _finishing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_skipIfAlreadyAllowed());
    });
  }

  Future<void> _skipIfAlreadyAllowed() async {
    if (await onboardingNotificationPermissionAllowed()) {
      await _complete(notificationsEnabled: true);
    }
  }

  Future<void> _allow() async {
    final granted = await requestOnboardingNotificationPermission();
    await _complete(notificationsEnabled: granted);
  }

  Future<void> _maybeLater() {
    return _complete(notificationsEnabled: false);
  }

  Future<void> _complete({required bool notificationsEnabled}) async {
    if (_finishing) return;
    _finishing = true;
    try {
      await completeOnboardingSession(
        ref,
        notificationsEnabled: notificationsEnabled,
      );
    } on Object {
      _finishing = false;
      return;
    }
    if (mounted) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            OnboardingHeader(
              currentStep: 3,
              totalSteps: 3,
              onBack: () => popOrGoHome(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: r.screenPadding,
                child: Column(
                  children: [
                    VGapPx(16),
                    const OnboardingIllustration(asset: 'notif_bell'),
                    VGapPx(20),
                    const OnboardingTitle(
                      title: 'Stay in the loop',
                      subtitle: Text(
                        'Get alerts for order updates, delivery status, price drops and seller replies — nothing else.',
                      ),
                    ),
                    VGapPx(24),
                    const FeatureCard(
                      icon: Icons.local_shipping_outlined,
                      iconColor: AppColors.brandOrange,
                      label: 'Order & delivery updates',
                    ),
                    VGapPx(10),
                    const FeatureCard(
                      icon: Icons.local_offer_outlined,
                      iconColor: AppColors.brandOrange,
                      label: 'Deals near you',
                    ),
                    VGapPx(10),
                    const FeatureCard(
                      icon: Icons.chat_bubble_outline_rounded,
                      iconColor: AppColors.navy,
                      label: 'Seller replies',
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: r.screenPadding.copyWith(bottom: r.rh(8)),
              child: PrimaryButton(
                label: 'Allow Notifications',
                pill: true,
                isLoading: _finishing,
                onPressed: _finishing
                    ? null
                    : () {
                        unawaited(_allow());
                      },
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: r.rh(16)),
              child: Center(
                child: SecondaryTextButton(
                  label: 'Maybe later',
                  onPressed: () {
                    if (_finishing) return;
                    unawaited(_maybeLater());
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
