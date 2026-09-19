import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/network/api_url_resolver.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../onboarding/data/shop_photo_picker_service.dart';

/// Optional UPI QR photo picker used on onboarding and store payment settings.
class UpiQrUploadCard extends ConsumerStatefulWidget {
  const UpiQrUploadCard({
    super.key,
    this.localPath,
    this.remoteUrl,
    required this.onChanged,
  });

  final String? localPath;
  final String? remoteUrl;
  final ValueChanged<String?> onChanged;

  @override
  ConsumerState<UpiQrUploadCard> createState() => _UpiQrUploadCardState();
}

enum _QrSheetAction { gallery, camera, remove }

class _UpiQrUploadCardState extends ConsumerState<UpiQrUploadCard> {
  bool _picking = false;

  bool get _hasImage {
    final local = widget.localPath;
    if (local != null && local.isNotEmpty) return true;
    final remote = widget.remoteUrl;
    return remote != null && remote.isNotEmpty;
  }

  Future<void> _openSheet() async {
    if (_picking) return;
    final action = await showModalBottomSheet<_QrSheetAction>(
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
                  key: const Key('upi_qr_gallery'),
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from gallery'),
                  onTap: () => Navigator.pop(context, _QrSheetAction.gallery),
                ),
                ListTile(
                  key: const Key('upi_qr_camera'),
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Take a photo'),
                  onTap: () => Navigator.pop(context, _QrSheetAction.camera),
                ),
                if (_hasImage)
                  ListTile(
                    key: const Key('upi_qr_remove'),
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                    ),
                    title: const Text('Remove QR'),
                    onTap: () => Navigator.pop(context, _QrSheetAction.remove),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _QrSheetAction.gallery:
        await _pick(ShopPhotoPickSource.gallery);
      case _QrSheetAction.camera:
        await _pick(ShopPhotoPickSource.camera);
      case _QrSheetAction.remove:
        widget.onChanged(null);
    }
  }

  Future<void> _pick(ShopPhotoPickSource source) async {
    setState(() => _picking = true);
    try {
      final picked = await ref
          .read(shopPhotoPickerServiceProvider)
          .pickImage(source);
      if (!mounted || picked == null) return;
      widget.onChanged(picked);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'UPI QR (optional)',
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        VGapPx(8),
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.rw(14)),
          child: InkWell(
            key: const Key('upi_qr_upload_card'),
            onTap: _picking ? null : _openSheet,
            borderRadius: BorderRadius.circular(r.rw(14)),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(r.rw(14)),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(r.rw(14)),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  _QrPreview(
                    localPath: widget.localPath,
                    remoteUrl: widget.remoteUrl,
                    picking: _picking,
                  ),
                  HGapPx(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _hasImage ? 'QR code added' : 'Upload your UPI QR',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(15),
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        VGapPx(4),
                        Text(
                          _hasImage
                              ? 'Tap to replace or remove'
                              : 'Customers can scan this to pay',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _hasImage ? LucideIcons.pencil : LucideIcons.plus,
                    size: r.sp(18),
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QrPreview extends StatelessWidget {
  const _QrPreview({
    required this.localPath,
    required this.remoteUrl,
    required this.picking,
  });

  final String? localPath;
  final String? remoteUrl;
  final bool picking;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(56);
    Widget child;
    if (picking) {
      child = const CircularProgressIndicator(strokeWidth: 2);
    } else if (localPath != null && localPath!.isNotEmpty) {
      child = Image.file(File(localPath!), fit: BoxFit.cover);
    } else {
      final resolved = ApiUrlResolver.resolve(remoteUrl);
      child = resolved == null
          ? Icon(
              LucideIcons.qrCode,
              size: r.sp(22),
              color: AppColors.textMuted,
            )
          : Image.network(resolved, fit: BoxFit.cover);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(r.rw(10)),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: child,
    );
  }
}
