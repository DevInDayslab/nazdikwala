import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/onboarding_widgets.dart';
import '../../../core/widgets/primary_button.dart';
import '../../profile/application/profile_provider.dart';
import '../../profile/presentation/profile_photo_picker.dart';
import '../application/onboarding_permissions.dart';
import '../application/onboarding_provider.dart';

class NameScreen extends ConsumerStatefulWidget {
  const NameScreen({super.key});

  @override
  ConsumerState<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends ConsumerState<NameScreen> {
  late final TextEditingController _nameController;
  File? _pickedPhoto;
  var _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existingName = ref.read(onboardingProvider).fullName;
    _nameController = TextEditingController(text: existingName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await pickProfilePhoto(context);
    if (!mounted || picked == null) return;
    setState(() => _pickedPhoto = picked);
  }

  Future<void> _continue() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter your name')));
      return;
    }
    if (_isSaving) return;

    ref.read(onboardingProvider.notifier).setFullName(name);
    setState(() => _isSaving = true);
    try {
      if (AppConfig.useApi) {
        await ref.read(profileProvider.notifier).updateName(name);
        final photo = _pickedPhoto;
        if (photo != null) {
          await ref
              .read(profileProvider.notifier)
              .updateProfileImage(await photo.readAsBytes());
        }
      }
      if (!mounted) return;
      await advanceOnboarding(context, ref, pushNext: true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final photo = _pickedPhoto;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            const OnboardingHeader(currentStep: 1, totalSteps: 3),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: r.screenPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VGapPx(16),
                    const Center(
                      child: OnboardingIllustration(
                        asset: 'name_id',
                      ),
                    ),
                    VGapPx(20),
                    const OnboardingTitle(
                      title: 'What should we call you?',
                      subtitle: Text(
                        'Enter your name so we can personalise your experience.',
                      ),
                    ),
                    VGapPx(28),
                    Text(
                      'Your Name',
                      style: r.labelMedium.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    VGapPx(8),
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) {
                        if (!_isSaving) _continue();
                      },
                      decoration: InputDecoration(
                        hintText: 'Enter your name',
                        prefixIcon: Icon(
                          Icons.person_outline_rounded,
                          color: AppColors.textMuted,
                          size: r.rw(22),
                        ),
                      ),
                    ),
                    VGapPx(12),
                    // Optional photo, kept small so the step stays simple.
                    Row(
                      children: [
                        if (photo != null) ...[
                          CircleAvatar(
                            radius: r.rw(16),
                            backgroundImage: FileImage(photo),
                          ),
                          HGapPx(8),
                        ],
                        TextButton.icon(
                          onPressed: _isSaving ? null : _pickPhoto,
                          icon: Icon(
                            photo == null
                                ? Icons.add_a_photo_outlined
                                : Icons.edit_outlined,
                            size: r.rw(18),
                          ),
                          label: Text(
                            photo == null
                                ? 'Add a photo (optional)'
                                : 'Change photo',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.welcomeLink,
                          ),
                        ),
                        if (photo != null)
                          IconButton(
                            tooltip: 'Remove photo',
                            onPressed: _isSaving
                                ? null
                                : () => setState(() => _pickedPhoto = null),
                            icon: Icon(
                              Icons.close_rounded,
                              size: r.rw(18),
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: r.screenPadding.copyWith(bottom: r.rh(24)),
              child: PrimaryButton(
                label: 'Continue',
                trailingIcon: Icons.arrow_forward_rounded,
                pill: true,
                onPressed: _isSaving ? null : _continue,
                isLoading: _isSaving,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
