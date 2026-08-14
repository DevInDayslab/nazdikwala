import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/onboarding_widgets.dart';
import '../../../core/widgets/primary_button.dart';

class LocationScreen extends StatelessWidget {
  const LocationScreen({super.key});

  Future<void> _requestLocation(BuildContext context) async {
    final status = await Permission.locationWhenInUse.request();

    if (!context.mounted) return;

    if (status.isGranted) {
      context.push(AppRoutes.address);
    } else {
      context.push(AppRoutes.locationDenied);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OnboardingHeader(
              currentStep: 2,
              totalSteps: 3,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: r.screenPadding,
                child: Column(
                  children: [
                    VGapPx(32),
                    const HeroIconBox(icon: Icons.location_on_rounded),
                    VGapPx(28),
                    Text(
                      'Where should we deliver?',
                      textAlign: TextAlign.center,
                      style: r.titleLarge,
                    ),
                    VGapPx(8),
                    Text(
                      'Allow location access to see shops, services and prices closest to you.',
                      textAlign: TextAlign.center,
                      style: r.bodyLarge,
                    ),
                    VGapPx(28),
                    const FeatureCard(
                      icon: Icons.near_me_rounded,
                      iconColor: AppColors.success,
                      label: 'Nearby shops & delivery ETAs',
                    ),
                    VGapPx(12),
                    const FeatureCard(
                      icon: Icons.local_offer_outlined,
                      iconColor: AppColors.orange,
                      label: 'Accurate local pricing',
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: r.screenPadding.copyWith(bottom: r.rh(12)),
              child: PrimaryButton(
                label: 'Allow Location Access',
                onPressed: () => _requestLocation(context),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: r.rh(24)),
              child: Center(
                child: TextButton(
                  onPressed: () => context.push(AppRoutes.address),
                  child: Text(
                    'Enter address manually instead',
                    style: r.bodyMedium,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
