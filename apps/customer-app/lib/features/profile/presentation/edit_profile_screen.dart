import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/profile_provider.dart';
import '../data/profile_models.dart';
import 'profile_screen.dart';
import 'widgets/edit_profile_widgets.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _cityController;
  DateTime? _dateOfBirth;
  String _gender = '';
  var _initialized = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _cityController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) {
      return;
    }
    _hydrateFromState();
    _initialized = true;
  }

  void _hydrateFromState() {
    final onboarding = ref.read(onboardingProvider);
    final profile = ref.read(profileProvider);
    _nameController.text = onboarding.fullName.isNotEmpty
        ? onboarding.fullName
        : 'Rahul Sharma';
    _emailController.text = profile.email;
    _cityController.text = onboarding.city.isNotEmpty
        ? onboarding.city
        : (profile.addresses.isNotEmpty ? profile.addresses.first.city : '');
    _dateOfBirth = profile.dateOfBirth;
    _gender = profile.gender;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - 25),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 13, now.month, now.day),
      helpText: 'Date of Birth',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: AppColors.homeNavActive,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) {
      return;
    }
    setState(() => _dateOfBirth = picked);
  }

  Future<void> _pickGender() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.r.radiusXl),
        ),
      ),
      builder: (context) {
        final r = context.r;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(8), r.rw(8), r.rh(12)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: r.rw(36),
                    height: r.rh(4),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(r.rw(999)),
                    ),
                  ),
                ),
                VGapPx(16),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
                  child: Text(
                    'Gender',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                VGapPx(8),
                ...ProfileGenders.options.map((option) {
                  final isSelected = option == _gender;
                  return ListTile(
                    title: Text(
                      option,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(
                            LucideIcons.check,
                            size: r.sp(18),
                            color: AppColors.homeNavActive,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(option),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
    if (selected == null) {
      return;
    }
    setState(() => _gender = selected);
  }

  void _save() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    if (name.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name and email are required')),
      );
      return;
    }

    ref.read(onboardingProvider.notifier).setFullName(name);
    ref
        .read(onboardingProvider.notifier)
        .setAddress(city: _cityController.text.trim());
    ref
        .read(profileProvider.notifier)
        .updateProfileDetails(
          email: email,
          gender: _gender,
          dateOfBirth: _dateOfBirth,
        );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profile updated')));
    context.pop();
  }

  void _discard() {
    context.pop();
  }

  void _changeAvatar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Avatar updates will be available soon')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final phone = ProfileScreen.formatPhone(
      ref.watch(onboardingProvider).phoneNumber,
    );

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        child: Column(
          children: [
            EditProfileHeader(onBack: _discard),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  r.screenPadding.left,
                  r.rh(8),
                  r.screenPadding.right,
                  r.rh(28),
                ),
                children: [
                  const EditProfileTitle(),
                  VGapPx(24),
                  EditProfileAvatar(
                    avatarUrl: ProfileConstants.defaultAvatarUrl,
                    onChangeAvatar: _changeAvatar,
                  ),
                  VGapPx(28),
                  EditProfileField(
                    label: 'Full Name',
                    icon: LucideIcons.user,
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                  ),
                  VGapPx(16),
                  EditProfileField(
                    label: 'Phone Number',
                    icon: LucideIcons.smartphone,
                    value: phone,
                    readOnly: true,
                  ),
                  VGapPx(16),
                  EditProfileField(
                    label: 'Email Address',
                    icon: LucideIcons.mail,
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  VGapPx(16),
                  EditProfileField(
                    label: 'Date of Birth',
                    icon: LucideIcons.calendar,
                    value: _dateOfBirth == null
                        ? null
                        : ProfileDateFormat.longDate(_dateOfBirth!),
                    hint: 'Select date',
                    showChevron: true,
                    onTap: _pickDateOfBirth,
                  ),
                  VGapPx(16),
                  EditProfileField(
                    label: 'Gender',
                    icon: LucideIcons.users,
                    value: _gender.isEmpty ? null : _gender,
                    hint: 'Select gender',
                    showChevron: true,
                    onTap: _pickGender,
                  ),
                  VGapPx(16),
                  EditProfileField(
                    label: 'City',
                    icon: LucideIcons.mapPin,
                    controller: _cityController,
                    textCapitalization: TextCapitalization.words,
                  ),
                  VGapPx(28),
                  EditProfileActions(onSave: _save, onDiscard: _discard),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
