import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/location/save_chosen_place.dart';
import '../../../core/routing/app_back.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Coming back from a later step: stay here instead of auto-advancing.
      if (GoRouterState.of(context).extra == onboardingBackExtra) return;
      unawaited(_skipIfAlreadyAllowed());
    });
  }

  Future<void> _skipIfAlreadyAllowed() async {
    final alreadyChosen = ref.read(onboardingProvider).hasUserChosenLocation;
    final allowed = await ref
        .read(locationServiceProvider)
        .hasUsablePermission();
    if (!mounted) return;
    if (alreadyChosen || allowed) {
      await advanceOnboarding(context, ref);
    }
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
      if (error.failure == DeviceLocationFailure.permissionDenied) {
        context.push(AppRoutes.locationDenied);
      }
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
    await showLocationPickerSheet(context);
    await _continueIfChosen();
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
              currentStep: 2,
              totalSteps: 3,
              onBack: () => context.go(AppRoutes.name),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: r.screenPadding,
                child: Column(
                  children: [
                    VGapPx(16),
                    const OnboardingIllustration(asset: 'location_map'),
                    VGapPx(20),
                    const OnboardingTitle(
                      title: 'Where should we deliver?',
                      subtitle: Text(
                        'Allow location access or choose your area. We need this to show shops and prices near you.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: r.screenPadding.copyWith(bottom: r.rh(12)),
              child: PrimaryButton(
                label: 'Use Current Location',
                leadingIcon: Icons.location_on_outlined,
                pill: true,
                isLoading: _detecting,
                onPressed: _detecting ? null : _requestLocation,
              ),
            ),
            Padding(
              padding: r.screenPadding.copyWith(bottom: r.rh(24)),
              child: PrimaryButton(
                label: 'Choose Manually',
                leadingIcon: Icons.map_outlined,
                pill: true,
                outlined: true,
                onPressed: _detecting ? null : _chooseLocality,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
