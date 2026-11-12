import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/location/save_chosen_place.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/onboarding_widgets.dart';
import '../../../core/widgets/primary_button.dart';
import '../../home/presentation/location_picker_sheet.dart';
import '../application/onboarding_permissions.dart';
import '../application/onboarding_provider.dart';

class LocationDeniedScreen extends ConsumerStatefulWidget {
  const LocationDeniedScreen({super.key});

  @override
  ConsumerState<LocationDeniedScreen> createState() =>
      _LocationDeniedScreenState();
}

class _LocationDeniedScreenState extends ConsumerState<LocationDeniedScreen> {
  var _busy = false;

  Future<void> _continueIfChosen() async {
    if (!mounted) return;
    if (ref.read(onboardingProvider).hasUserChosenLocation) {
      await advanceOnboarding(context, ref);
    }
  }

  Future<void> _tryAgain() async {
    setState(() => _busy = true);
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
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not detect your current location')),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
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
    final iconSize = r.sq(0.185);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OnboardingHeader(
              currentStep: 2,
              totalSteps: 3,
              onBack: () => popOrGoHome(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: r.screenPadding,
                child: Column(
                  children: [
                    VGapPx(32),
                    Container(
                      width: iconSize,
                      height: iconSize,
                      decoration: BoxDecoration(
                        color: AppColors.errorBg,
                        borderRadius: BorderRadius.circular(r.rw(18)),
                      ),
                      child: Icon(
                        Icons.location_off_rounded,
                        color: AppColors.error,
                        size: iconSize * 0.5,
                      ),
                    ),
                    VGapPx(24),
                    Text(
                      'Location access denied',
                      textAlign: TextAlign.center,
                      style: r.titleLarge,
                    ),
                    VGapPx(8),
                    Text(
                      "Without location, we can't show shops and prices near you accurately. Enable GPS, or choose your locality.",
                      textAlign: TextAlign.center,
                      style: r.bodyLarge,
                    ),
                    VGapPx(28),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(r.rw(20)),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(r.radiusLg),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'To enable manually:',
                            style: r.bodyMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          VGapPx(16),
                          const _StepRow(
                            number: '1',
                            text: 'Open phone Settings > Apps > Nazdikwala',
                          ),
                          VGapPx(12),
                          const _StepRow(
                            number: '2',
                            text: 'Turn on Location permission',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: r.screenPadding.copyWith(bottom: r.rh(12)),
              child: PrimaryButton(
                label: 'Try Again',
                isLoading: _busy,
                onPressed: _busy ? null : _tryAgain,
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: r.rh(24)),
              child: Center(
                child: TextButton(
                  onPressed: _busy ? null : _chooseLocality,
                  child: Text(
                    'Choose locality',
                    style: r.bodyMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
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

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.text,
  });

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final badgeSize = r.rw(28);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: badgeSize,
          height: badgeSize,
          decoration: BoxDecoration(
            color: const Color(0xFFEEF0FF),
            borderRadius: BorderRadius.circular(r.rw(8)),
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: r.labelMedium.copyWith(color: AppColors.primary),
          ),
        ),
        HGapPx(12),
        Expanded(
          child: Text(text, style: r.bodyMedium),
        ),
      ],
    );
  }
}
