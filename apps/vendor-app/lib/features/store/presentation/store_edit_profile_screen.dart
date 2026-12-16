import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';

Future<bool> openStoreEditProfileScreen(
  BuildContext context, {
  required String initialShopName,
  required Future<void> Function(String shopName) onSaveName,
  required VoidCallback onChangeBanner,
  required VoidCallback onChangePhoto,
  required Future<void> Function() onDeleteAccount,
}) async {
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => StoreEditProfileScreen(
        initialShopName: initialShopName,
        onSaveName: onSaveName,
        onChangeBanner: onChangeBanner,
        onChangePhoto: onChangePhoto,
        onDeleteAccount: onDeleteAccount,
      ),
    ),
  );
  return saved ?? false;
}

class StoreEditProfileScreen extends StatefulWidget {
  const StoreEditProfileScreen({
    super.key,
    required this.initialShopName,
    required this.onSaveName,
    required this.onChangeBanner,
    required this.onChangePhoto,
    required this.onDeleteAccount,
  });

  final String initialShopName;
  final Future<void> Function(String shopName) onSaveName;
  final VoidCallback onChangeBanner;
  final VoidCallback onChangePhoto;
  final Future<void> Function() onDeleteAccount;

  @override
  State<StoreEditProfileScreen> createState() => _StoreEditProfileScreenState();
}

class _StoreEditProfileScreenState extends State<StoreEditProfileScreen> {
  late final TextEditingController _nameController;
  String? _nameError;
  String? _formError;
  bool _saving = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialShopName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (_saving || _deleting) return;
    Navigator.of(context).maybePop();
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'Your shop catalog will be removed and this phone number can be used to sign up again. This cannot be undone.',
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

    setState(() {
      _formError = null;
      _deleting = true;
    });
    try {
      await widget.onDeleteAccount();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _formError = error is ApiException
            ? error.message
            : 'Could not delete account. Try again.';
      });
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final nameError = name.isEmpty ? 'Enter your shop name' : null;
    if (nameError != null) {
      setState(() {
        _nameError = nameError;
        _formError = null;
      });
      return;
    }

    setState(() {
      _nameError = null;
      _formError = null;
      _saving = true;
    });
    try {
      await widget.onSaveName(name);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _formError = error is ApiException
            ? error.message
            : 'Could not save profile. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(8),
                  r.rh(4),
                  r.rw(8),
                  r.rh(8),
                ),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('store_edit_profile_back'),
                      onPressed: _saving ? null : _handleBack,
                      icon: Icon(
                        LucideIcons.arrowLeft,
                        size: r.sp(22),
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Edit profile',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(18),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    SizedBox(width: r.rw(48)),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    r.screenPadding.left,
                    r.rh(8),
                    r.screenPadding.right,
                    r.rh(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const Key('store_edit_profile_name'),
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 255,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: 'Shop name',
                          errorText: _nameError,
                          counterText: '',
                          filled: true,
                          fillColor: AppColors.surface,
                        ),
                        onChanged: (_) {
                          if (_nameError != null) {
                            setState(() => _nameError = null);
                          }
                        },
                      ),
                      VGapPx(12),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(r.rw(16)),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            _ProfileMediaRow(
                              key: const Key('store_edit_profile_banner'),
                              icon: LucideIcons.image,
                              label: 'Shop background',
                              onTap: _saving ? null : widget.onChangeBanner,
                            ),
                            Divider(
                              height: 1,
                              color: AppColors.border,
                              indent: r.rw(48),
                            ),
                            _ProfileMediaRow(
                              key: const Key('store_edit_profile_photo'),
                              icon: LucideIcons.userRound,
                              label: 'Profile photo',
                              onTap: _saving ? null : widget.onChangePhoto,
                            ),
                          ],
                        ),
                      ),
                      if (_formError != null) ...[
                        VGapPx(12),
                        Text(
                          _formError!,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.screenPadding.left,
                  r.rh(12),
                  r.screenPadding.right,
                  r.rh(12) + bottomInset,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      key: const Key('store_edit_profile_save'),
                      onPressed: _saving || _deleting ? null : _save,
                      child: _saving
                          ? SizedBox(
                              height: r.rh(22),
                              width: r.rw(22),
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save changes'),
                    ),
                    VGapPx(4),
                    TextButton(
                      key: const Key('store_edit_profile_delete'),
                      onPressed: _saving || _deleting
                          ? null
                          : _confirmDeleteAccount,
                      child: _deleting
                          ? SizedBox(
                              height: r.rh(22),
                              width: r.rw(22),
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'Delete account',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                color: AppColors.error,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileMediaRow extends StatelessWidget {
  const _ProfileMediaRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(16),
            vertical: r.rh(14),
          ),
          child: Row(
            children: [
              Icon(icon, size: r.sp(18), color: AppColors.brandOrange),
              HGapPx(12),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14.5),
                    fontWeight: FontWeight.w600,
                    color: AppColors.vendorDark,
                  ),
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: r.sp(18),
                color: AppColors.vendorDarkTextMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
