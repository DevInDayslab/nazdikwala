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

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const OnboardingHeader(
              currentStep: 1,
              totalSteps: 3,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: r.screenPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VGapPx(20),
                    Text('What should we call you?', style: r.titleLarge),
                    VGapPx(8),
                    Text(
                      'Your name helps sellers and delivery partners address you correctly on orders and chats.',
                      style: r.bodyLarge,
                    ),
                    VGapPx(32),
                    Center(
                      child: _OnboardingPhotoButton(
                        photo: _pickedPhoto,
                        onTap: _isSaving ? null : _pickPhoto,
                        onRemove: _pickedPhoto == null || _isSaving
                            ? null
                            : () => setState(() => _pickedPhoto = null),
                      ),
                    ),
                    VGapPx(32),
                    Text(
                      'Full name',
                      style: r.labelMedium.copyWith(
                        color: AppColors.textPrimary,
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
                      decoration: const InputDecoration(
                        hintText: 'Enter your full name',
                      ),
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

class _OnboardingPhotoButton extends StatelessWidget {
  const _OnboardingPhotoButton({
    required this.photo,
    required this.onTap,
    this.onRemove,
  });

  final File? photo;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(120);
    final hasPhoto = photo != null;

    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ClipOval(
                  child: SizedBox(
                    width: size,
                    height: size,
                    child: hasPhoto
                        ? Image.file(photo!, fit: BoxFit.cover)
                        : ColoredBox(
                            color: const Color(0xFFEEF0FF),
                            child: Icon(
                              Icons.person_outline_rounded,
                              color: AppColors.primary,
                              size: size * 0.42,
                            ),
                          ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: r.rw(32),
                    height: r.rw(32),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.background,
                        width: r.rw(2.5),
                      ),
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      size: r.sp(15),
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        VGapPx(12),
        if (hasPhoto)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PhotoAction(
                label: 'Change photo',
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                onTap: onTap,
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: r.rw(8)),
                child: Text(
                  '•',
                  style: r.bodyMedium.copyWith(color: AppColors.textMuted),
                ),
              ),
              _PhotoAction(
                label: 'Remove',
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w400,
                onTap: onRemove,
              ),
            ],
          )
        else
          _PhotoAction(
            label: 'Add a photo (optional)',
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
            onTap: onTap,
          ),
      ],
    );
  }
}

class _PhotoAction extends StatelessWidget {
  const _PhotoAction({
    required this.label,
    required this.color,
    required this.fontWeight,
    this.onTap,
  });

  final String label;
  final Color color;
  final FontWeight fontWeight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: r.rh(6)),
        child: Text(
          label,
          style: r.bodyMedium.copyWith(
            fontWeight: fontWeight,
            color: color,
          ),
        ),
      ),
    );
  }
}
