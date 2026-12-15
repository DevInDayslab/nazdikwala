import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../domain/shop_qr.dart';
import 'shop_poster.dart';
import 'shop_poster_export.dart';

class ShopQrScreen extends StatefulWidget {
  ShopQrScreen({
    super.key,
    ShopQr? shopQr,
    this.onBack,
    this.onDownloadPdf,
    this.onShare,
  }) : shopQr = shopQr ?? ShopQrPreviewData.mock;

  final ShopQr shopQr;
  final VoidCallback? onBack;
  final VoidCallback? onDownloadPdf;
  final VoidCallback? onShare;

  @override
  State<ShopQrScreen> createState() => _ShopQrScreenState();
}

class _ShopQrScreenState extends State<ShopQrScreen> {
  final _posterKey = GlobalKey();
  var _busy = false;

  ShopQr get shopQr => widget.shopQr;

  void _handleBack(BuildContext context) {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  Future<void> _export(
    Future<void> Function(Rect? origin) action,
    VoidCallback? override,
  ) async {
    if (override != null) {
      override();
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final box = context.findRenderObject() as RenderBox?;
      await action(
        box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not prepare the poster. Please try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _handleDownloadPdf(BuildContext context) => _export(
    (origin) =>
        ShopPosterExport.sharePdf(_posterKey, shopQr, shareOrigin: origin),
    widget.onDownloadPdf,
  );

  Future<void> _handleSave() async {
    if (_busy) return;
    setState(() => _busy = true);
    var saved = false;
    try {
      await ShopPosterExport.saveToGallery(_posterKey, shopQr);
      saved = true;
    } catch (_) {}
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Saved to your photos'
              : 'Could not save. Allow photo access and try again.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _handleShare(BuildContext context) => _export(
    (origin) =>
        ShopPosterExport.shareImage(_posterKey, shopQr, shareOrigin: origin),
    widget.onShare,
  );

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(16),
                  r.rh(8),
                  r.rw(16),
                  r.rh(8),
                ),
                child: SizedBox(
                  height: r.rh(48),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: _CircularBackButton(
                          key: const Key('shop_qr_back'),
                          onPressed: () => _handleBack(context),
                        ),
                      ),
                      Text(
                        'Shop QR',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(18),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: r.screenPadding,
                  child: Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: RepaintBoundary(
                                key: _posterKey,
                                child: ShopPoster(shopQr: shopQr),
                              ),
                            ),
                          ),
                        ),
                      ),
                      VGapPx(16),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: r.rh(54),
                              child: OutlinedButton(
                                key: const Key('shop_qr_save_image'),
                                onPressed: _busy ? null : () => _handleSave(),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textPrimary,
                                  backgroundColor: AppColors.surface,
                                  side: const BorderSide(
                                    color: AppColors.border,
                                    width: 1.2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      r.rw(14),
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'Save image',
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(15),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          HGapPx(12),
                          Expanded(
                            child: SizedBox(
                              height: r.rh(54),
                              child: OutlinedButton(
                                key: const Key('shop_qr_download_pdf'),
                                onPressed: _busy
                                    ? null
                                    : () => _handleDownloadPdf(context),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textPrimary,
                                  backgroundColor: AppColors.surface,
                                  side: const BorderSide(
                                    color: AppColors.border,
                                    width: 1.2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      r.rw(14),
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'Download PDF',
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(15),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      VGapPx(12),
                      SizedBox(
                        width: double.infinity,
                        height: r.rh(54),
                        child: ElevatedButton(
                          key: const Key('shop_qr_share'),
                          onPressed: _busy ? null : () => _handleShare(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandOrange,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(r.rw(14)),
                            ),
                          ),
                          child: Text(
                            'Share',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(15),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      VGapPx(20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircularBackButton extends StatelessWidget {
  const _CircularBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(40);

    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(
            LucideIcons.chevronLeft,
            size: r.sp(20),
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
