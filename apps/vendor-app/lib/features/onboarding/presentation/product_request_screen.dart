import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/media_upload_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../data/master_product_request_repository.dart';
import '../data/shop_photo_picker_service.dart';

class ProductRequestScreen extends ConsumerStatefulWidget {
  const ProductRequestScreen({
    super.key,
    this.categorySlug,
  });

  final String? categorySlug;

  @override
  ConsumerState<ProductRequestScreen> createState() =>
      _ProductRequestScreenState();
}

class _ProductRequestScreenState extends ConsumerState<ProductRequestScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _mrpController;
  late final TextEditingController _descriptionController;
  String? _photoPath;
  bool _picking = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController()..addListener(_onChanged);
    _mrpController = TextEditingController()..addListener(_onChanged);
    _descriptionController = TextEditingController()..addListener(_onChanged);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _mrpController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  bool get _canSubmit {
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final mrp = int.tryParse(_mrpController.text.trim()) ?? 0;
    return title.isNotEmpty && description.isNotEmpty && mrp > 0 && !_submitting;
  }

  Future<void> _pickPhoto(ShopPhotoPickSource source) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picked = await ref
          .read(shopPhotoPickerServiceProvider)
          .pickImage(source);
      if (!mounted || picked == null) return;
      setState(() => _photoPath = picked);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _openPhotoActions() async {
    final action = await showModalBottomSheet<_PhotoAction>(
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
              children: [
                ListTile(
                  key: const Key('product_request_gallery'),
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from gallery'),
                  onTap: () => Navigator.pop(context, _PhotoAction.gallery),
                ),
                ListTile(
                  key: const Key('product_request_camera'),
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Take a photo'),
                  onTap: () => Navigator.pop(context, _PhotoAction.camera),
                ),
                if (_photoPath != null)
                  ListTile(
                    key: const Key('product_request_remove_photo'),
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                    ),
                    title: const Text('Remove photo'),
                    onTap: () => Navigator.pop(context, _PhotoAction.remove),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _PhotoAction.gallery:
        await _pickPhoto(ShopPhotoPickSource.gallery);
      case _PhotoAction.camera:
        await _pickPhoto(ShopPhotoPickSource.camera);
      case _PhotoAction.remove:
        setState(() => _photoPath = null);
    }
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final name = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final mrpRupees = int.parse(_mrpController.text.trim());

    setState(() => _submitting = true);
    try {
      if (AppConfig.useApi) {
        String? imageUrl;
        final photoPath = _photoPath;
        if (photoPath != null && photoPath.isNotEmpty) {
          imageUrl = await ref.read(mediaUploadServiceProvider).uploadImageFile(
                filePath: photoPath,
                purpose: 'product_image',
              );
        }
        await ref.read(masterProductRequestRepositoryProvider).create(
              name: name,
              description: description,
              mrpMinor: mrpRupees * 100,
              imageUrl: imageUrl,
              categorySlug: widget.categorySlug,
            );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Request sent to admin. We will add it to the list.'),
        ),
      );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send the request. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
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
                child: const _BackButton(),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: r.screenPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VGapPx(20),
                      Text(
                        'Request a product',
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
                        'Tell admin what is missing from the list. '
                        'They will add it to the catalogue.',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      VGapPx(24),
                      _PhotoSlot(
                        photoPath: _photoPath,
                        picking: _picking,
                        onTap: _openPhotoActions,
                      ),
                      VGapPx(20),
                      _LabeledField(
                        label: 'PRODUCT NAME',
                        controller: _titleController,
                        hintText: 'e.g. Amul Butter 100g',
                      ),
                      VGapPx(16),
                      _LabeledField(
                        label: 'MRP',
                        controller: _mrpController,
                        hintText: '30',
                        prefixText: '₹ ',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                      ),
                      VGapPx(16),
                      _LabeledField(
                        label: 'DESCRIPTION',
                        controller: _descriptionController,
                        hintText: 'What it is, size, brand, or variant',
                        maxLines: 4,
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
                    key: const Key('product_request_submit'),
                    onPressed: _canSubmit ? _submit : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.vendorDark,
                      disabledBackgroundColor:
                          AppColors.vendorDark.withValues(alpha: 0.45),
                      foregroundColor: Colors.white,
                      disabledForegroundColor:
                          Colors.white.withValues(alpha: 0.6),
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
                    child: _submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Send request'),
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

enum _PhotoAction { gallery, camera, remove }

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    required this.photoPath,
    required this.picking,
    required this.onTap,
  });

  final String? photoPath;
  final bool picking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final hasPhoto = photoPath != null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('product_request_photo'),
        onTap: picking ? null : onTap,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Ink(
          height: r.rh(148),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F8FC),
            borderRadius: BorderRadius.circular(r.rw(16)),
            border: Border.all(color: AppColors.border),
          ),
          child: hasPhoto
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(r.rw(16)),
                  child: Image.file(
                    File(photoPath!),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (picking)
                      SizedBox(
                        width: r.rw(24),
                        height: r.rw(24),
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Icon(
                        Icons.add_a_photo_outlined,
                        size: r.sp(26),
                        color: AppColors.brandOrange,
                      ),
                    VGapPx(10),
                    Text(
                      'Add product photo',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w700,
                        color: AppColors.vendorDark,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      'Optional',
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
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.controller,
    required this.hintText,
    this.prefixText,
    this.maxLines = 1,
    this.keyboardType,
    this.inputFormatters,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final String? prefixText;
  final int maxLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(11),
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 1.2,
          ),
        ),
        VGapPx(10),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          style: GoogleFonts.inter(
            fontSize: r.sp(15),
            fontWeight: FontWeight.w600,
            color: AppColors.vendorDark,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            prefixText: prefixText,
            hintStyle: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: EdgeInsets.symmetric(
              horizontal: r.rw(14),
              vertical: r.rh(14),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.rw(12)),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.rw(12)),
              borderSide: const BorderSide(
                color: AppColors.vendorDark,
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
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
