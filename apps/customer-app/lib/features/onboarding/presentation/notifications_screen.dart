import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/onboarding_widgets.dart';
import '../../../core/widgets/primary_button.dart';
import '../application/onboarding_permissions.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  var _ready = false;
  var _finishing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_skipIfAlreadyAllowed());
    });
  }

  Future<void> _skipIfAlreadyAllowed() async {
    if (await notificationPermissionAllowed()) {
      await _complete(notificationsEnabled: true);
      return;
    }
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _allow() async {
    final status = await Permission.notification.request();
    await _complete(notificationsEnabled: status.isGranted);
  }

  Future<void> _maybeLater() {
    return _complete(notificationsEnabled: false);
  }

  Future<void> _complete({required bool notificationsEnabled}) async {
    if (_finishing) return;
    _finishing = true;
    await completeOnboardingSession(
      ref,
      notificationsEnabled: notificationsEnabled,
    );
    if (mounted) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final badgeSize = r.rw(28);

    if (!_ready) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OnboardingHeader(
              currentStep: 3,
              totalSteps: 3,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: r.screenPadding,
                child: Column(
                  children: [
                    VGapPx(32),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const HeroIconBox(
                          icon: Icons.notifications_none_rounded,
                        ),
                        Positioned(
                          top: -r.rh(4),
                          right: -r.rw(4),
                          child: Container(
                            width: badgeSize,
                            height: badgeSize,
                            decoration: const BoxDecoration(
                              color: AppColors.orange,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '3',
                              style: r.labelMedium.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    VGapPx(28),
                    Text(
                      'Stay in the loop',
                      textAlign: TextAlign.center,
                      style: r.titleLarge,
                    ),
                    VGapPx(8),
                    Text(
                      'Get alerts for order updates, delivery status, price drops and replies from sellers — nothing else.',
                      textAlign: TextAlign.center,
                      style: r.bodyLarge,
                    ),
                    VGapPx(28),
                    const FeatureCard(
                      icon: Icons.local_shipping_outlined,
                      iconColor: AppColors.success,
                      label: 'Order & delivery updates',
                    ),
                    VGapPx(12),
                    const FeatureCard(
                      icon: Icons.local_offer_outlined,
                      iconColor: AppColors.orange,
                      label: 'Deals near you',
                    ),
                    VGapPx(12),
                    const FeatureCard(
                      icon: Icons.chat_bubble_outline_rounded,
                      iconColor: AppColors.primary,
                      label: 'Seller replies',
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: r.screenPadding.copyWith(bottom: r.rh(12)),
              child: PrimaryButton(
                label: 'Allow Notifications',
                onPressed: _finishing
                    ? null
                    : () {
                        unawaited(_allow());
                      },
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: r.rh(24)),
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
