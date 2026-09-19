import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/onboarding_widgets.dart';
import '../../../core/widgets/primary_button.dart';
import '../../home/presentation/widgets/location_picker_widgets.dart';
import '../../profile/application/profile_provider.dart';
import '../application/onboarding_permissions.dart';
import '../application/onboarding_provider.dart';

class AddressScreen extends ConsumerStatefulWidget {
  const AddressScreen({super.key});

  @override
  ConsumerState<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends ConsumerState<AddressScreen> {
  late final TextEditingController _houseController;
  late final TextEditingController _streetController;
  late final TextEditingController _cityController;
  late final TextEditingController _pincodeController;
  String _selectedLabel = 'Home';
  var _isSaving = false;

  @override
  void initState() {
    super.initState();
    final state = ref.read(onboardingProvider);
    _houseController = TextEditingController(text: state.houseNumber);
    _streetController = TextEditingController(text: state.street);
    _cityController = TextEditingController(text: state.city);
    _pincodeController = TextEditingController(text: state.pincode);
    _selectedLabel = state.addressLabel;
  }

  @override
  void dispose() {
    _houseController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _saveAndContinue() async {
    final houseNumber = _houseController.text.trim();
    final street = _streetController.text.trim();
    final city = _cityController.text.trim();
    final pincode = _pincodeController.text.trim();

    if (houseNumber.isEmpty || street.isEmpty || city.isEmpty || pincode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete your address details')),
      );
      return;
    }

    setState(() => _isSaving = true);
    ref.read(onboardingProvider.notifier).setAddress(
          houseNumber: houseNumber,
          street: street,
          city: city,
          pincode: pincode,
          addressLabel: _selectedLabel,
        );

    if (AppConfig.useApi) {
      final messenger = ScaffoldMessenger.of(context);
      unawaited(() async {
        try {
          await ref.read(profileProvider.notifier).createAddressFromOnboarding(
                houseNumber: houseNumber,
                street: street,
                city: city,
                pincode: pincode,
                addressLabel: _selectedLabel,
              );
        } catch (error) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                error.toString().replaceFirst('Exception: ', ''),
              ),
            ),
          );
        }
      }());
    }

    if (!mounted) return;
    await advanceOnboarding(context, ref, pushNext: true);
    if (mounted) {
      setState(() => _isSaving = false);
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VGapPx(16),
                    const OnboardingIconBox(
                      icon: Icons.location_on_rounded,
                      backgroundColor: AppColors.successBg,
                      iconColor: AppColors.success,
                    ),
                    VGapPx(20),
                    Text('Confirm your address', style: r.titleLarge),
                    VGapPx(8),
                    Text(
                      'We found your area — add a few details so sellers and riders can find your door.',
                      style: r.bodyLarge,
                    ),
                    VGapPx(20),
                    _LocationDetectedCard(
                      summary: locationPickerSubtitle(ref.watch(onboardingProvider)),
                      onChange: () => context.push(AppRoutes.location),
                    ),
                    VGapPx(12),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(r.rw(14)),
                      decoration: BoxDecoration(
                        color: AppColors.warningBg,
                        borderRadius: BorderRadius.circular(r.radiusSm),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.warning,
                            size: r.sp(18),
                          ),
                          HGapPx(10),
                          Expanded(
                            child: Text(
                              'GPS gets your area, not your exact door. Add flat/house details below.',
                              style: r.labelMedium.copyWith(
                                color: AppColors.warning,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    VGapPx(24),
                    TextField(
                      controller: _houseController,
                      decoration: const InputDecoration(
                        labelText: 'House / Flat No.',
                        hintText: 'e.g. 24B',
                      ),
                    ),
                    VGapPx(16),
                    TextField(
                      controller: _streetController,
                      decoration: const InputDecoration(
                        labelText: 'Street / Area',
                      ),
                    ),
                    VGapPx(16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _cityController,
                            decoration: const InputDecoration(
                              labelText: 'City',
                            ),
                          ),
                        ),
                        HGapPx(12),
                        Expanded(
                          child: TextField(
                            controller: _pincodeController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Pincode',
                            ),
                          ),
                        ),
                      ],
                    ),
                    VGapPx(20),
                    Text('Label', style: r.labelMedium),
                    VGapPx(10),
                    Row(
                      children: [
                        _LabelChip(
                          label: 'Home',
                          icon: Icons.home_outlined,
                          isSelected: _selectedLabel == 'Home',
                          onTap: () => setState(() => _selectedLabel = 'Home'),
                        ),
                        HGapPx(8),
                        _LabelChip(
                          label: 'Work',
                          icon: Icons.work_outline_rounded,
                          isSelected: _selectedLabel == 'Work',
                          onTap: () => setState(() => _selectedLabel = 'Work'),
                        ),
                        HGapPx(8),
                        _LabelChip(
                          label: 'Other',
                          icon: null,
                          isSelected: _selectedLabel == 'Other',
                          onTap: () => setState(() => _selectedLabel = 'Other'),
                        ),
                      ],
                    ),
                    VGapPx(24),
                  ],
                ),
              ),
            ),
            Padding(
              padding: r.screenPadding.copyWith(bottom: r.rh(24)),
              child: PrimaryButton(
                label: 'Save & Continue',
                onPressed: _isSaving ? null : _saveAndContinue,
                isLoading: _isSaving,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationDetectedCard extends StatelessWidget {
  const _LocationDetectedCard({
    required this.summary,
    required this.onChange,
  });

  final String summary;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.successBg,
        borderRadius: BorderRadius.circular(r.radiusSm),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: AppColors.success,
            size: r.sp(20),
          ),
          HGapPx(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Location detected',
                  style: r.bodyMedium.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: r.rh(2)),
                Text(
                  summary,
                  style: r.labelSmall,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onChange,
            child: Text(
              'Change',
              style: r.bodyMedium.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _LabelChip extends StatelessWidget {
  const _LabelChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: r.rw(16),
          vertical: r.rh(10),
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(r.rw(24)),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: r.iconSm,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
              HGapPx(6),
            ],
            Text(
              label,
              style: r.bodyMedium.copyWith(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
