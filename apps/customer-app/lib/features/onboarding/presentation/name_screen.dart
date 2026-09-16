import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/onboarding_widgets.dart';
import '../../../core/widgets/primary_button.dart';
import '../../profile/application/profile_provider.dart';
import '../application/onboarding_permissions.dart';
import '../application/onboarding_provider.dart';

class NameScreen extends ConsumerStatefulWidget {
  const NameScreen({super.key});

  @override
  ConsumerState<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends ConsumerState<NameScreen> {
  late final TextEditingController _nameController;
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

  Future<void> _continue() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      ref.read(onboardingProvider.notifier).setFullName(name);
      if (AppConfig.useApi) {
        await ref.read(profileProvider.notifier).updateName(name);
      }
      if (!mounted) return;
      await advanceOnboarding(context, ref, pushNext: true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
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
              currentStep: 1,
              totalSteps: 3,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: r.screenPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VGapPx(24),
                    const OnboardingIconBox(icon: Icons.person_outline_rounded),
                    VGapPx(24),
                    Text('What should we call you?', style: r.titleLarge),
                    VGapPx(8),
                    Text(
                      'Your name helps sellers and delivery partners address you correctly on orders and chats.',
                      style: r.bodyLarge,
                    ),
                    VGapPx(28),
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        hintText: 'e.g. Rahul Sharma',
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
