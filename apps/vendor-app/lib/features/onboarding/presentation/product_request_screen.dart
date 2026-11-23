import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/media/image_crop_spec.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/media_upload_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/vendor_onboarding_provider.dart';
import '../data/shop_photo_picker_service.dart';
import 'shop_photo_crop_screen.dart';

const _descriptionMaxChars = 2000;

class ProductRequestScreen extends ConsumerStatefulWidget {
  const ProductRequestScreen({
    super.key,
    this.categorySlug,
    this.isDish = false,
    this.defaultSection,
  });

  final String? categorySlug;
  final bool isDish;
  final String? defaultSection;

  @override
  ConsumerState<ProductRequestScreen> createState() =>
      _ProductRequestScreenState();
}

class _ProductRequestScreenState extends ConsumerState<ProductRequestScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _mrpController;
  late final TextEditingController _sellingController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _sectionController;
  String? _photoPath;
  String? _imageUrl;
  bool _picking = false;
  bool _submitting = false;
  bool _enhancing = false;
  bool? _isVeg;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController()..addListener(_onChanged);
    _mrpController = TextEditingController()..addListener(_onMrpChanged);
    _sellingController = TextEditingController()..addListener(_onChanged);
    _descriptionController = TextEditingController()..addListener(_onChanged);
    _sectionController = TextEditingController(text: widget.defaultSection ?? '');
    _isVeg = widget.isDish ? true : null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _mrpController.dispose();
    _sellingController.dispose();
    _descriptionController.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  void _onMrpChanged() {
    final mrp = int.tryParse(_mrpController.text.trim());
    if (_sellingController.text.trim().isEmpty && mrp != null && mrp > 0) {
      _sellingController.text = '$mrp';
    }
    _onChanged();
  }

  bool get _canSubmit {
    final title = _titleController.text.trim();
    final mrp = int.tryParse(_mrpController.text.trim()) ?? 0;
    final selling = int.tryParse(_sellingController.text.trim()) ?? 0;
    return title.isNotEmpty &&
        mrp > 0 &&
        selling > 0 &&
        selling <= mrp &&
        !_submitting;
  }

  Future<void> _pickPhoto(ShopPhotoPickSource source) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picked = await ref
          .read(shopPhotoPickerServiceProvider)
          .pickImage(source);
      if (!mounted || picked == null) return;
      final cropped = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => ShopPhotoCropScreen(
            sourcePath: picked,
            spec: ImageCropSpec.catalogProduct,
          ),
        ),
      );
      if (!mounted || cropped == null) return;
      setState(() => _photoPath = cropped);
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

  Future<void> _enhancePhoto() async {
    final photoPath = _photoPath;
    if (photoPath == null || _enhancing) return;
    setState(() => _enhancing = true);
    try {
      final uploader = ref.read(mediaUploadServiceProvider);
      final uploaded = await uploader.uploadImage(
        filePath: photoPath,
        purpose: 'product_image',
      );
      final enhanced = await uploader.enhanceImage(
        uploaded.assetId,
        kind: widget.isDish ? 'dish' : 'product',
      );
      if (!mounted) return;
      setState(() {
        _photoPath = enhanced.localPath ?? photoPath;
        _imageUrl = enhanced.url;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo enhanced')),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _enhancing = false);
    }
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final name = _titleController.text.trim();
    final mrpRupees = int.parse(_mrpController.text.trim());
    final sellingRupees = int.parse(_sellingController.text.trim());

    setState(() => _submitting = true);
    try {
      var imageUrl = _imageUrl;
      final photoPath = _photoPath;
      if (AppConfig.useApi &&
          imageUrl == null &&
          photoPath != null &&
          photoPath.isNotEmpty) {
        imageUrl = await ref
            .read(mediaUploadServiceProvider)
            .uploadImageFile(filePath: photoPath, purpose: 'product_image');
      }
      if (!mounted) return;
      Navigator.of(context).pop(
        OnboardingCatalogItem(
          name: name,
          priceRupees: sellingRupees,
          mrpRupees: mrpRupees,
          imageUrl: imageUrl ?? photoPath,
          sectionName: _sectionController.text.trim().isEmpty
              ? null
              : _sectionController.text.trim(),
          isVeg: _isVeg,
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not add this item. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7FB),
        body: Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 220,
              child: IgnorePointer(child: _BottomGlow()),
            ),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      r.rw(16),
                      r.rh(8),
                      r.rw(16),
                      0,
                    ),
                    child: const _BackButton(),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        r.rw(20),
                        r.rh(2),
                        r.rw(20),
                        r.rh(16),
                      ),
                      child: Column(
                        children: [
                          const _HeroIllustration(),
                          VGapPx(6),
                          Text(
                            'Add a product',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(26),
                              fontWeight: FontWeight.w800,
                              color: AppColors.vendorDark,
                              height: 1.15,
                              letterSpacing: -0.5,
                            ),
                          ),
                          VGapPx(6),
                          Text(
                            "Add a photo, MRP, and the price you sell it for.\n"
                            "It goes live on your storefront right away.",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(13.5),
                              fontWeight: FontWeight.w400,
                              color: AppColors.textSecondary,
                              height: 1.45,
                            ),
                          ),
                          VGapPx(16),
                          _FormCard(
                            photoPath: _photoPath,
                            picking: _picking,
                            enhancing: _enhancing,
                            onPhotoTap: _openPhotoActions,
                            onEnhance: _photoPath == null ? null : _enhancePhoto,
                            titleController: _titleController,
                            mrpController: _mrpController,
                            sellingController: _sellingController,
                            sectionController: _sectionController,
                            descriptionController: _descriptionController,
                            isDish: widget.isDish,
                            isVeg: _isVeg,
                            onVegChanged: (value) => setState(() => _isVeg = value),
                            canSubmit: _canSubmit,
                            submitting: _submitting,
                            onSubmit: _submit,
                          ),
                          VGapPx(16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                LucideIcons.shieldCheck,
                                size: r.sp(14),
                                color: AppColors.textMuted,
                              ),
                              SizedBox(width: r.rw(6)),
                              Flexible(
                                child: Text(
                                  'It goes live now. Admin can review it later.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(12),
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          VGapPx(8),
                        ],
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

enum _PhotoAction { gallery, camera, remove }

class _BottomGlow extends StatelessWidget {
  const _BottomGlow();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0x00FFF1E8),
            AppColors.pendingBg.withValues(alpha: 0.7),
          ],
        ),
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.photoPath,
    required this.picking,
    required this.enhancing,
    required this.onPhotoTap,
    required this.onEnhance,
    required this.titleController,
    required this.mrpController,
    required this.sellingController,
    required this.sectionController,
    required this.descriptionController,
    required this.isDish,
    required this.isVeg,
    required this.onVegChanged,
    required this.canSubmit,
    required this.submitting,
    required this.onSubmit,
  });

  final String? photoPath;
  final bool picking;
  final bool enhancing;
  final VoidCallback onPhotoTap;
  final VoidCallback? onEnhance;
  final TextEditingController titleController;
  final TextEditingController mrpController;
  final TextEditingController sellingController;
  final TextEditingController sectionController;
  final TextEditingController descriptionController;
  final bool isDish;
  final bool? isVeg;
  final ValueChanged<bool> onVegChanged;
  final bool canSubmit;
  final bool submitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(14), r.rw(16), r.rh(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: r.rw(24),
            offset: Offset(0, r.rh(8)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PhotoSlot(photoPath: photoPath, picking: picking, onTap: onPhotoTap),
          if (onEnhance != null) ...[
            VGapPx(8),
            TextButton(
              onPressed: enhancing ? null : onEnhance,
              child: Text(enhancing ? 'Enhancing…' : 'Enhance with AI'),
            ),
          ],
          VGapPx(14),
          _LabeledField(
            label: 'PRODUCT NAME',
            controller: titleController,
            hintText: 'e.g. Amul Butter 100g',
            icon: LucideIcons.package,
            textCapitalization: TextCapitalization.words,
          ),
          VGapPx(12),
          _LabeledField(
            label: 'CATEGORY',
            controller: sectionController,
            hintText: 'e.g. Dairy',
            icon: LucideIcons.folder,
            textCapitalization: TextCapitalization.words,
          ),
          VGapPx(12),
          _LabeledField(
            label: 'MRP',
            controller: mrpController,
            hintText: '30',
            icon: LucideIcons.tag,
            prefixText: '₹ ',
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
          ),
          VGapPx(12),
          _LabeledField(
            label: 'SELLING PRICE',
            controller: sellingController,
            hintText: '28',
            icon: LucideIcons.banknote,
            prefixText: '₹ ',
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
          ),
          if (isDish) ...[
            VGapPx(12),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Veg'),
                  selected: isVeg == true,
                  onSelected: (_) => onVegChanged(true),
                ),
                SizedBox(width: r.rw(8)),
                ChoiceChip(
                  label: const Text('Non-veg'),
                  selected: isVeg == false,
                  onSelected: (_) => onVegChanged(false),
                ),
              ],
            ),
          ],
          VGapPx(12),
          _LabeledField(
            label: 'DESCRIPTION',
            controller: descriptionController,
            hintText: 'What it is, size, brand, or variant',
            icon: LucideIcons.fileText,
            maxLines: 3,
            maxLength: _descriptionMaxChars,
            textCapitalization: TextCapitalization.sentences,
          ),
          VGapPx(14),
          SizedBox(
            height: r.rh(50),
            child: ElevatedButton(
              key: const Key('product_request_submit'),
              onPressed: canSubmit ? onSubmit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandOrange,
                disabledBackgroundColor: AppColors.brandOrange.withValues(
                  alpha: 0.4,
                ),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white.withValues(alpha: 0.7),
                elevation: 0,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.rh(26)),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Add to catalog'),
            ),
          ),
        ],
      ),
    );
  }
}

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
    final radius = r.rw(16);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('product_request_photo'),
        onTap: picking ? null : onTap,
        borderRadius: BorderRadius.circular(radius),
        child: hasPhoto
            ? ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: SizedBox(
                  height: r.rh(118),
                  width: double.infinity,
                  child: Image.file(File(photoPath!), fit: BoxFit.cover),
                ),
              )
            : CustomPaint(
                painter: _DashedRRectPainter(
                  color: const Color(0xFFFFC9A8),
                  fillColor: const Color(0xFFFFF4EC),
                  radius: radius,
                ),
                child: SizedBox(
                  height: r.rh(118),
                  width: double.infinity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (picking)
                        SizedBox(
                          width: r.rw(24),
                          height: r.rw(24),
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.brandOrange,
                          ),
                        )
                      else
                        Icon(
                          Icons.add_a_photo_outlined,
                          size: r.sp(28),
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
                      VGapPx(2),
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
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.controller,
    required this.hintText,
    required this.icon,
    this.prefixText,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final String? prefixText;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isMultiline = maxLines > 1;
    final formatters = [
      ...?inputFormatters,
      if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
    ];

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
        VGapPx(8),
        Stack(
          children: [
            TextField(
              controller: controller,
              maxLines: maxLines,
              minLines: isMultiline ? maxLines : 1,
              keyboardType: keyboardType,
              inputFormatters: formatters,
              textCapitalization: textCapitalization,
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
                prefixIcon: Padding(
                  padding: EdgeInsets.only(
                    left: r.rw(12),
                    right: r.rw(6),
                    top: isMultiline ? r.rh(12) : 0,
                  ),
                  child: Icon(icon, size: r.sp(18), color: AppColors.textMuted),
                ),
                prefixIconConstraints: BoxConstraints(
                  minWidth: r.rw(40),
                  minHeight: isMultiline ? 0 : r.rh(44),
                ),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: EdgeInsets.fromLTRB(
                  r.rw(12),
                  r.rh(12),
                  r.rw(14),
                  isMultiline ? r.rh(24) : r.rh(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(r.rw(14)),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(r.rw(14)),
                  borderSide: const BorderSide(
                    color: AppColors.brandOrange,
                    width: 1.4,
                  ),
                ),
              ),
            ),
            if (maxLength != null)
              Positioned(
                right: r.rw(12),
                bottom: r.rh(8),
                child: Text(
                  '${controller.text.length}/$maxLength',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
          ],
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

    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        onTap: () => Navigator.maybePop(context),
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: 'Back',
          child: Container(
            width: r.rw(40),
            height: r.rw(40),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(
              LucideIcons.chevronLeft,
              size: r.sp(22),
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroIllustration extends StatelessWidget {
  const _HeroIllustration();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return SizedBox(
      height: r.rh(108),
      width: r.rw(168),
      child: const CustomPaint(painter: _HeroPainter()),
    );
  }
}

class _HeroPainter extends CustomPainter {
  const _HeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final blob = Paint()..color = const Color(0xFFFFE8D6);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height * 0.62),
        width: size.width * 0.92,
        height: size.height * 0.48,
      ),
      blob,
    );

    _spark(canvas, Offset(cx - size.width * 0.38, size.height * 0.22), 5);
    _spark(canvas, Offset(cx + size.width * 0.4, size.height * 0.3), 4);
    _spark(canvas, Offset(cx + size.width * 0.28, size.height * 0.12), 3.2);

    final boxTop = size.height * 0.46;
    final boxW = size.width * 0.5;
    final boxH = size.height * 0.34;
    final left = cx - boxW / 2;
    final right = cx + boxW / 2;
    final bottom = boxTop + boxH;

    final flapPaint = Paint()..color = const Color(0xFFFFC49A);
    final flapDark = Paint()..color = const Color(0xFFFFA56C);
    final leftFlap = Path()
      ..moveTo(left, boxTop)
      ..lineTo(left - boxW * 0.18, boxTop - boxH * 0.28)
      ..lineTo(cx - 4, boxTop - boxH * 0.08)
      ..close();
    final rightFlap = Path()
      ..moveTo(right, boxTop)
      ..lineTo(right + boxW * 0.18, boxTop - boxH * 0.28)
      ..lineTo(cx + 4, boxTop - boxH * 0.08)
      ..close();
    canvas.drawPath(leftFlap, flapPaint);
    canvas.drawPath(rightFlap, flapDark);

    final bottleW = size.width * 0.16;
    final bottleH = size.height * 0.42;
    final bottleLeft = cx - bottleW / 2;
    final bottleTop = size.height * 0.1;
    final bottleR = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        bottleLeft,
        bottleTop + bottleH * 0.18,
        bottleW,
        bottleH * 0.82,
      ),
      Radius.circular(bottleW * 0.28),
    );
    canvas.drawRRect(bottleR, Paint()..color = const Color(0xFFFF7A3A));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, bottleTop + bottleH * 0.16),
          width: bottleW * 0.55,
          height: bottleH * 0.22,
        ),
        Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFE85D1C),
    );
    canvas.drawCircle(
      Offset(cx + bottleW * 0.16, bottleTop + bottleH * 0.48),
      bottleW * 0.12,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );

    final front = Path()
      ..moveTo(left, boxTop)
      ..lineTo(right, boxTop)
      ..lineTo(right - boxW * 0.06, bottom)
      ..lineTo(left + boxW * 0.06, bottom)
      ..close();
    canvas.drawPath(front, Paint()..color = const Color(0xFFFFB080));

    final inner = Path()
      ..moveTo(left + boxW * 0.08, boxTop)
      ..lineTo(right - boxW * 0.08, boxTop)
      ..lineTo(cx, boxTop + boxH * 0.22)
      ..close();
    canvas.drawPath(inner, Paint()..color = const Color(0xFFFFE0C8));
  }

  void _spark(Canvas canvas, Offset c, double s) {
    final paint = Paint()
      ..color = const Color(0xFFFFB080)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(c.dx, c.dy - s), Offset(c.dx, c.dy + s), paint);
    canvas.drawLine(Offset(c.dx - s, c.dy), Offset(c.dx + s, c.dy), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.color,
    required this.fillColor,
    required this.radius,
  });

  final Color color;
  final Color fillColor;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.drawRRect(rect, Paint()..color = fillColor);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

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
    return oldDelegate.color != color ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.radius != radius;
  }
}
