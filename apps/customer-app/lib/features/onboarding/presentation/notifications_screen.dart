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
              onBack: () =>
                  context.go(AppRoutes.location, extra: onboardingBackExtra),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: r.screenPadding,
                child: Column(
                  children: [
                    VGapPx(4),
                    const OnboardingIllustration(
                      asset: 'notif_bell',
                      size: 150,
                    ),
                    VGapPx(12),
                    const OnboardingTitle(
                      title: 'Stay in the loop',
                      subtitle: Text(
                        'Get alerts for order updates, delivery status, price drops and seller replies — nothing else.',
                      ),
                    ),
                    VGapPx(18),
                    const _AlertTile(
                      icon: Icons.local_shipping_outlined,
                      fill: Icons.local_shipping,
                      color: AppColors.brandOrange,
                      title: 'Order & delivery updates',
                      subtitle: 'Packed, out for delivery, delivered',
                    ),
                    VGapPx(10),
                    const _AlertTile(
                      icon: Icons.local_offer_outlined,
                      fill: Icons.local_offer,
                      color: Color(0xFF16A34A),
                      title: 'Deals near you',
                      subtitle: 'Price drops from shops around you',
                    ),
                    VGapPx(10),
                    const _AlertTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      fill: Icons.chat_bubble_rounded,
                      color: Color(0xFF4F46E5),
                      title: 'Seller replies',
                      subtitle: 'Answers to your questions and chats',
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: r.screenPadding.copyWith(top: r.rh(16), bottom: r.rh(8)),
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

/// Notification type row: duotone icon badge, title, hint and a check.
class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.icon,
    required this.fill,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final IconData fill;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final badge = r.rw(42);
    return Container(
      padding: EdgeInsets.all(r.rw(10)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(16)),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: badge,
            height: badge,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r.rw(12)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  color.withValues(alpha: 0.16),
                  color.withValues(alpha: 0.06),
                ],
              ),
            ),
            // Duotone: soft filled glyph under a crisp outline.
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  fill,
                  size: r.sp(22),
                  color: color.withValues(alpha: 0.28),
                ),
                Icon(icon, size: r.sp(22), color: color),
              ],
            ),
          ),
          SizedBox(width: r.rw(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: r.bodyLarge.copyWith(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: r.rh(2)),
                Text(
                  subtitle,
                  style: r.bodyLarge.copyWith(
                    fontSize: r.sp(12),
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: r.rw(22),
            height: r.rw(22),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.12),
            ),
            child: Icon(Icons.check_rounded, size: r.sp(14), color: color),
          ),
        ],
      ),
    );
  }
}
