import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/network/api_client.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../auth/application/auth_provider.dart';
import '../../notifications/application/push_notifications_provider.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/profile_provider.dart';
import '../data/profile_models.dart';
import 'profile_photo_picker.dart';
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
  var _hydratedFromApi = false;
  var _isSaving = false;
  var _isUploadingAvatar = false;
  var _isDeletingAccount = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _cityController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileProvider.notifier).loadProfile(force: true);
    });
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
    _nameController.text = profile.name.isNotEmpty
        ? profile.name
        : onboarding.fullName;
    _emailController.text = profile.email;
    _cityController.text = profile.addresses.isNotEmpty
        ? profile.addresses
              .firstWhere(
                (address) => address.isDefault,
                orElse: () => profile.addresses.first,
              )
              .city
        : onboarding.city;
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
                    style: GoogleFonts.figtree(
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
                      style: GoogleFonts.figtree(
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

  Future<void> _changeAvatar() async {
    final picked = await pickProfilePhoto(context);
    if (!mounted || picked == null) return;

    setState(() => _isUploadingAvatar = true);
    try {
      final bytes = await picked.readAsBytes();
      await ref.read(profileProvider.notifier).updateProfileImage(bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile photo updated')));
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
      }
    }
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Name is required')));
      return;
    }
    if (email.isNotEmpty && !_isValidEmail(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid email address')),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    ref.read(onboardingProvider.notifier).setFullName(name);
    ref
        .read(onboardingProvider.notifier)
        .setAddress(city: _cityController.text.trim());
    context.pop();
    unawaited(() async {
      try {
        await ref
            .read(profileProvider.notifier)
            .saveProfileDetails(
              name: name,
              email: email.isEmpty ? null : email,
              gender: _gender.isEmpty ? null : _gender,
              dateOfBirth: _dateOfBirth,
              city: _cityController.text.trim(),
            );
        messenger.showSnackBar(
          const SnackBar(content: Text('Profile updated')),
        );
      } on ApiException catch (error) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
      } catch (error) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }());
  }

  void _discard() {
    context.pop();
  }

  Future<void> _confirmDeleteAccount() async {
    if (_isDeletingAccount || _isSaving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          "This permanently deletes your account and data. You can't undo this.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _deleteAccount();
  }

  Future<void> _deleteAccount() async {
    setState(() => _isDeletingAccount = true);
    try {
      await ref.read(profileProvider.notifier).deleteAccount();
      await unregisterCustomerPushNotifications(ref);
      await ref.read(authRepositoryProvider).logout();
      ref.read(onboardingProvider.notifier).reset();
      if (!mounted) return;
      context.go(AppRoutes.welcome);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isDeletingAccount = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final profile = ref.watch(profileProvider);
    final onboarding = ref.watch(onboardingProvider);

    if (profile.isLoaded && !_hydratedFromApi) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _hydrateFromState();
        setState(() => _hydratedFromApi = true);
      });
    }

    final phone = ProfileScreen.formatPhone(
      profile.phone.isNotEmpty ? profile.phone : onboarding.phoneNumber,
    );
    final avatarUrl = profile.profileImageUrl;

    if (profile.errorMessage != null && !profile.isLoaded) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: r.screenPadding,
              child: Text(
                profile.errorMessage!,
                textAlign: TextAlign.center,
                style: r.bodyMedium.copyWith(color: AppColors.error),
              ),
            ),
          ),
        ),
      );
    }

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
                    avatarUrl: avatarUrl,
                    onChangeAvatar: _changeAvatar,
                    isUploading: _isUploadingAvatar,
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
                  EditProfileActions(
                    onSave: _save,
                    onDiscard: _discard,
                    isSaving: _isSaving || _isDeletingAccount,
                  ),
                  VGapPx(16),
                  if (_isDeletingAccount)
                    const Center(child: CircularProgressIndicator())
                  else
                    Center(
                      child: TextButton(
                        onPressed: _confirmDeleteAccount,
                        child: Text(
                          'Delete account',
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(15),
                            fontWeight: FontWeight.w600,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
