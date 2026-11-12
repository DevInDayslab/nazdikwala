import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/shop_location_provider.dart';
import '../application/vendor_onboarding_submit.dart';
import '../application/vendor_onboarding_provider.dart';
import '../data/shop_photo_picker_service.dart';
import '../data/vendor_branding_local_store.dart';
import '../domain/onboarding_steps.dart';
import '../domain/store_banner_image.dart';
import 'business_category_screen.dart';
import '../../../core/media/image_crop_spec.dart';
import 'shop_photo_crop_screen.dart';

class StoreBannerScreen extends ConsumerStatefulWidget {
  const StoreBannerScreen({super.key, required this.shopName});

  final String shopName;

  @override
  ConsumerState<StoreBannerScreen> createState() => _StoreBannerScreenState();
}

class _StoreBannerScreenState extends ConsumerState<StoreBannerScreen> {
  String? _bannerPath;
  String? _profileImagePath;
  bool _picking = false;
  bool _pickingProfile = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final draft = ref.read(vendorOnboardingDraftProvider);
      final local = await ref.read(vendorBrandingLocalStoreProvider).read();
      if (!mounted) return;
      setState(() {
        _bannerPath ??= draft.coverImagePath ?? local.coverImagePath;
        _profileImagePath ??= draft.profileImagePath ?? local.profileImagePath;
      });
    });
  }

  String get _displayName {
    final trimmed = widget.shopName.trim();
    return trimmed.isEmpty ? 'Your shop' : trimmed;
  }

  String get _initials {
    final parts = _displayName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length.clamp(0, 2)).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String get _locationLine {
    final location = ref.watch(shopLocationProvider).location;
    final area = location?.areaLabel.split(',').first.trim();
    if (area == null || area.isEmpty) {
      return 'Your area · nearby';
    }
    return '$area · 120 m away';
  }

  Future<void> _pickBanner(ShopPhotoPickSource source) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picked = await ref
          .read(shopPhotoPickerServiceProvider)
          .pickImage(source);
      if (!mounted || picked == null) return;

      final bytes = await File(picked).length();
      if (!mounted) return;
      if (bytes > StoreBannerImage.maxBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Banner must be 5 MB or smaller.')),
        );
        return;
      }

      final cropped = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => ShopPhotoCropScreen(
            sourcePath: picked,
            spec: ImageCropSpec.storeBanner,
          ),
        ),
      );
      if (!mounted || cropped == null) return;
      setState(() => _bannerPath = cropped);
      await _persistCurrentBranding();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t use this photo. Try another.')),
      );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _pickProfilePhoto(ShopPhotoPickSource source) async {
    if (_pickingProfile) return;
    setState(() => _pickingProfile = true);
    try {
      final picked = await ref
          .read(shopPhotoPickerServiceProvider)
          .pickImage(source);
      if (!mounted || picked == null) return;

      final cropped = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => ShopPhotoCropScreen(sourcePath: picked),
        ),
      );
      if (!mounted || cropped == null) return;
      setState(() => _profileImagePath = cropped);
      await _persistCurrentBranding();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t use this photo. Try another.')),
      );
    } finally {
      if (mounted) setState(() => _pickingProfile = false);
    }
  }

  Future<void> _openProfilePhotoActions() async {
    final action = await showModalBottomSheet<_BannerSheetAction>(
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  padding: r.screenPadding,
                  child: Text(
                    _profileImagePath == null
                        ? 'Shop profile photo'
                        : 'Update profile photo',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w800,
                      color: AppColors.vendorDark,
                    ),
                  ),
                ),
                VGapPx(8),
                ListTile(
                  key: const Key('shop_photo_gallery'),
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.vendorDark,
                  ),
                  title: Text(
                    'Choose from gallery',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w600,
                      color: AppColors.vendorDark,
                    ),
                  ),
                  onTap: () =>
                      Navigator.pop(context, _BannerSheetAction.gallery),
                ),
                ListTile(
                  key: const Key('shop_photo_camera'),
                  leading: const Icon(
                    Icons.photo_camera_outlined,
                    color: AppColors.vendorDark,
                  ),
                  title: Text(
                    'Take a photo',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w600,
                      color: AppColors.vendorDark,
                    ),
                  ),
                  onTap: () =>
                      Navigator.pop(context, _BannerSheetAction.camera),
                ),
                if (_profileImagePath != null)
                  ListTile(
                    key: const Key('shop_photo_remove'),
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                    ),
                    title: Text(
                      'Remove photo',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                    onTap: () =>
                        Navigator.pop(context, _BannerSheetAction.remove),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || action == null) return;
    switch (action) {
      case _BannerSheetAction.gallery:
        await _pickProfilePhoto(ShopPhotoPickSource.gallery);
      case _BannerSheetAction.camera:
        await _pickProfilePhoto(ShopPhotoPickSource.camera);
      case _BannerSheetAction.remove:
        setState(() => _profileImagePath = null);
    }
  }

  Future<void> _openUploadActions() async {
    final hasBanner = _bannerPath != null;
    final action = await showModalBottomSheet<_BannerSheetAction>(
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  padding: r.screenPadding,
                  child: Text(
                    hasBanner ? 'Store banner' : 'Upload banner',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w800,
                      color: AppColors.vendorDark,
                    ),
                  ),
                ),
                VGapPx(8),
                ListTile(
                  key: const Key('store_banner_gallery'),
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.vendorDark,
                  ),
                  title: Text(
                    hasBanner ? 'Replace from gallery' : 'Choose from gallery',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w600,
                      color: AppColors.vendorDark,
                    ),
                  ),
                  onTap: () =>
                      Navigator.pop(context, _BannerSheetAction.gallery),
                ),
                ListTile(
                  key: const Key('store_banner_camera'),
                  leading: const Icon(
                    Icons.photo_camera_outlined,
                    color: AppColors.vendorDark,
                  ),
                  title: Text(
                    hasBanner ? 'Replace with camera' : 'Take a photo',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w600,
                      color: AppColors.vendorDark,
                    ),
                  ),
                  onTap: () =>
                      Navigator.pop(context, _BannerSheetAction.camera),
                ),
                if (hasBanner)
                  ListTile(
                    key: const Key('store_banner_remove'),
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                    ),
                    title: Text(
                      'Remove banner',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                    onTap: () =>
                        Navigator.pop(context, _BannerSheetAction.remove),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || action == null) return;
    switch (action) {
      case _BannerSheetAction.gallery:
        await _pickBanner(ShopPhotoPickSource.gallery);
      case _BannerSheetAction.camera:
        await _pickBanner(ShopPhotoPickSource.camera);
      case _BannerSheetAction.remove:
        setState(() => _bannerPath = null);
    }
  }

  bool get _canContinue {
    final banner = _bannerPath?.trim();
    final photo = _profileImagePath?.trim();
    return banner != null &&
        banner.isNotEmpty &&
        photo != null &&
        photo.isNotEmpty;
  }

  Future<void> _persistCurrentBranding() async {
    final updated = ref
        .read(vendorOnboardingDraftProvider)
        .copyWith(
          shopName: _displayName,
          coverImagePath: _bannerPath,
          profileImagePath: _profileImagePath,
        );
    final paths = await persistOnboardingBrandingPaths(ref, updated);
    if (!mounted) return;
    setState(() {
      _bannerPath = paths.coverImagePath ?? _bannerPath;
      _profileImagePath = paths.profileImagePath ?? _profileImagePath;
    });
    ref
        .read(vendorOnboardingDraftProvider.notifier)
        .update(
          (_) => updated.copyWith(
            coverImagePath: paths.coverImagePath ?? updated.coverImagePath,
            profileImagePath:
                paths.profileImagePath ?? updated.profileImagePath,
          ),
        );
  }

  Future<void> _goNext() async {
    if (!_canContinue) return;
    await _persistCurrentBranding();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BusinessCategoryScreen(shopName: _displayName),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VGapPx(16),
              Padding(
                padding: r.screenPadding,
                child: Row(
                  children: [
                    const _BackButton(),
                    HGapPx(12),
                    const Expanded(
                      child: _StepProgress(
                        currentStep: OnboardingSteps.storeBanner,
                        totalSteps: OnboardingSteps.total,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: r.screenPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VGapPx(28),
                      Text(
                        'Add your store banner',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(26),
                          fontWeight: FontWeight.w800,
                          color: AppColors.vendorDark,
                          height: 1.2,
                          letterSpacing: -0.4,
                        ),
                      ),
                      VGapPx(10),
                      Text(
                        'This wide image sits at the top of your shop page '
                        'in the customer app.',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      VGapPx(24),
                      _BannerUploadSlot(
                        bannerPath: _bannerPath,
                        picking: _picking,
                        onTap: _openUploadActions,
                      ),
                      VGapPx(24),
                      Text(
                        'SHOP PROFILE PHOTO',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                          letterSpacing: 1.2,
                        ),
                      ),
                      VGapPx(12),
                      _ProfilePhotoPicker(
                        key: const Key('shop_photo_picker'),
                        photoPath: _profileImagePath,
                        initials: _initials,
                        picking: _pickingProfile,
                        onTap: _openProfilePhotoActions,
                      ),
                      VGapPx(28),
                      Text(
                        'HOW CUSTOMERS WILL SEE IT',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                          letterSpacing: 1.2,
                        ),
                      ),
                      VGapPx(12),
                      _CustomerPreviewCard(
                        bannerPath: _bannerPath,
                        profileImagePath: _profileImagePath,
                        shopName: _displayName,
                        initials: _initials,
                        locationLine: _locationLine,
                      ),
                      VGapPx(14),
                      Text(
                        'A real photo of your shelves or counter works '
                        'better than a logo.',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12.5),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      VGapPx(24),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: r.screenPadding,
                child: SizedBox(
                  width: double.infinity,
                  height: r.rh(54),
                  child: ElevatedButton(
                    key: const Key('store_banner_next'),
                    onPressed: _canContinue ? _goNext : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.vendorDark,
                      disabledBackgroundColor: AppColors.vendorDark.withValues(
                        alpha: 0.45,
                      ),
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white.withValues(
                        alpha: 0.6,
                      ),
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(r.radiusMd),
                      ),
                      textStyle: GoogleFonts.inter(
                        fontSize: r.sp(16),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('Next'),
                  ),
                ),
              ),
              VGapPx(24),
            ],
          ),
        ),
      ),
    );
  }
}

enum _BannerSheetAction { gallery, camera, remove }

class _BannerUploadSlot extends StatelessWidget {
  const _BannerUploadSlot({
    required this.bannerPath,
    required this.picking,
    required this.onTap,
  });

  final String? bannerPath;
  final bool picking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final hasBanner = bannerPath != null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('store_banner_upload'),
        onTap: picking ? null : onTap,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: CustomPaint(
          painter: hasBanner
              ? null
              : const _DashedRRectPainter(
                  color: Color(0xFFC5CAD3),
                  fillColor: Color(0xFFF7F8FC),
                ),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r.rw(16)),
              border: hasBanner ? Border.all(color: AppColors.border) : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: AspectRatio(
              aspectRatio: StoreBannerImage.aspectRatio,
              child: hasBanner
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        _PickedPhoto(bannerPath!),
                        Positioned(
                          right: r.rw(12),
                          bottom: r.rh(12),
                          child: Container(
                            width: r.rw(36),
                            height: r.rw(36),
                            decoration: BoxDecoration(
                              color: AppColors.brandOrange,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.surface,
                                width: 2.5,
                              ),
                            ),
                            child: Icon(
                              Icons.edit_rounded,
                              size: r.sp(16),
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (picking)
                          SizedBox(
                            width: r.rw(28),
                            height: r.rw(28),
                            child: const CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.brandOrange,
                            ),
                          )
                        else
                          Container(
                            width: r.rw(44),
                            height: r.rw(44),
                            decoration: const BoxDecoration(
                              color: AppColors.brandOrange,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.add_rounded,
                              size: r.sp(26),
                              color: Colors.white,
                            ),
                          ),
                        VGapPx(12),
                        Text(
                          'Upload banner',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(15),
                            fontWeight: FontWeight.w700,
                            color: AppColors.vendorDark,
                          ),
                        ),
                        VGapPx(6),
                        Text(
                          StoreBannerImage.sizeHint,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w400,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfilePhotoPicker extends StatelessWidget {
  const _ProfilePhotoPicker({
    super.key,
    required this.photoPath,
    required this.initials,
    required this.picking,
    required this.onTap,
  });

  final String? photoPath;
  final String initials;
  final bool picking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final hasPhoto = photoPath != null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: picking ? null : onTap,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Container(
          padding: EdgeInsets.all(r.rw(14)),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.rw(16)),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: r.rw(64),
                height: r.rw(64),
                decoration: BoxDecoration(
                  color: AppColors.vendorDark,
                  borderRadius: BorderRadius.circular(r.rw(14)),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasPhoto
                    ? _PickedPhoto(photoPath!, cachePx: 192)
                    : Center(
                        child: Text(
                          initials,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(18),
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
              ),
              HGapPx(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasPhoto ? 'Profile photo added' : 'Add profile photo',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                        color: AppColors.vendorDark,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      'Shown on your shop card and Store tab',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12.5),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (picking)
                SizedBox(
                  width: r.rw(22),
                  height: r.rw(22),
                  child: const CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(
                  Icons.add_a_photo_outlined,
                  size: r.sp(22),
                  color: AppColors.brandOrange,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerPreviewCard extends StatelessWidget {
  const _CustomerPreviewCard({
    required this.bannerPath,
    required this.profileImagePath,
    required this.shopName,
    required this.initials,
    required this.locationLine,
  });

  final String? bannerPath;
  final String? profileImagePath;
  final String shopName;
  final String initials;
  final String locationLine;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(16)),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.vendorDark.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: StoreBannerImage.aspectRatio,
            child: bannerPath != null
                ? _PickedPhoto(bannerPath!)
                : ColoredBox(
                    color: const Color(0xFFE8EAEE),
                    child: Center(
                      child: Text(
                        'Banner preview',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              r.rw(14),
              r.rh(14),
              r.rw(14),
              r.rh(16),
            ),
            child: Row(
              children: [
                Container(
                  width: r.rw(42),
                  height: r.rw(42),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.vendorDark,
                    borderRadius: BorderRadius.circular(r.rw(10)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: profileImagePath != null
                      ? _PickedPhoto(profileImagePath!, cachePx: 128)
                      : Text(
                          initials,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(14),
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                ),
                HGapPx(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shopName,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w800,
                          color: AppColors.vendorDark,
                          height: 1.25,
                        ),
                      ),
                      SizedBox(height: r.rh(4)),
                      Text(
                        locationLine,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12.5),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PickedPhoto extends StatelessWidget {
  const _PickedPhoto(this.path, {this.cachePx});

  final String path;
  final int? cachePx;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth =
        cachePx ??
        (MediaQuery.sizeOf(context).width * dpr).round().clamp(64, 2048);
    return Image.file(
      File(path),
      key: ValueKey(path),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: false,
      cacheWidth: cacheWidth,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE8EAEE)),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.fillColor});

  final Color color;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(16);
    final rect = RRect.fromRectAndRadius(Offset.zero & size, radius);

    canvas.drawRRect(rect, Paint()..color = fillColor);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    const dash = 6.0;
    const gap = 4.0;
    final path = Path()..addRRect(rect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.fillColor != fillColor;
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: () => Navigator.maybePop(context),
      child: Tooltip(
        message: 'Back',
        child: Container(
          width: r.rw(38),
          height: r.rw(38),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusSm),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(
            Icons.chevron_left_rounded,
            size: r.sp(22),
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.currentStep, required this.totalSteps});

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Text(
          'Step $currentStep of $totalSteps',
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        HGapPx(12),
        Expanded(
          child: Row(
            children: List.generate(totalSteps, (index) {
              final isActive = index < currentStep;
              return Expanded(
                child: Container(
                  height: r.rh(4),
                  margin: EdgeInsets.only(left: index == 0 ? 0 : r.rw(4)),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.brandOrange
                        : const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(r.rw(4)),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
