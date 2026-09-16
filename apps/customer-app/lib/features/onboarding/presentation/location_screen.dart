import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/location/save_chosen_place.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/onboarding_widgets.dart';
import '../../../core/widgets/primary_button.dart';
import '../../home/presentation/location_picker_sheet.dart';
import '../application/onboarding_permissions.dart';
import '../application/onboarding_provider.dart';

class LocationScreen extends ConsumerStatefulWidget {
  const LocationScreen({super.key});

  @override
  ConsumerState<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends ConsumerState<LocationScreen> {
  var _detecting = false;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_skipIfAlreadyAllowed());
    });
  }

  Future<void> _skipIfAlreadyAllowed() async {
    final alreadyChosen = ref.read(onboardingProvider).hasUserChosenLocation;
    final allowed =
        await ref.read(locationServiceProvider).hasUsablePermission();
    if (!mounted) return;
    if (alreadyChosen || allowed) {
      await advanceOnboarding(context, ref);
      return;
    }
    setState(() => _ready = true);
  }

  Future<void> _continueIfChosen() async {
    if (!mounted) return;
    if (ref.read(onboardingProvider).hasUserChosenLocation) {
      await advanceOnboarding(context, ref);
    }
  }

  Future<void> _requestLocation() async {
    setState(() => _detecting = true);
    try {
      final suggestion = await captureDevicePlace(ref);
      if (!mounted) return;
      saveChosenPlace(ref, suggestion);
      await advanceOnboarding(context, ref);
    } on DeviceLocationException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
      context.push(AppRoutes.locationDenied);
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not detect your current location')),
      );
    } finally {
      if (mounted) {
        setState(() => _detecting = false);
      }
    }
  }

  Future<void> _chooseLocality() async {
    await showLocationPickerSheet(context, requireChoice: true);
    await _continueIfChosen();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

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
                      'Allow location access or choose your area. We need this to show shops and prices near you.',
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
                isLoading: _detecting,
                onPressed: _detecting ? null : _requestLocation,
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: r.rh(24)),
              child: Center(
                child: TextButton(
                  onPressed: _detecting ? null : _chooseLocality,
                  child: Text(
                    'Choose locality',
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
