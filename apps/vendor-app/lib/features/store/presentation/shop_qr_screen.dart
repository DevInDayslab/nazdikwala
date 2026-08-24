import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../domain/shop_qr.dart';

class ShopQrScreen extends StatelessWidget {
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

  void _handleBack(BuildContext context) {
    if (onBack != null) {
      onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _handleDownloadPdf(BuildContext context) {
    if (onDownloadPdf != null) {
      onDownloadPdf!();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Download PDF coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _handleShare(BuildContext context) {
    if (onShare != null) {
      onShare!();
      return;
    }
    Clipboard.setData(ClipboardData(text: shopQr.qrPayload));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied ${shopQr.shopId} shop link'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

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
                      const Spacer(flex: 2),
                      _ShopQrCard(shopQr: shopQr),
                      const Spacer(flex: 3),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: r.rh(54),
                              child: OutlinedButton(
                                key: const Key('shop_qr_download_pdf'),
                                onPressed: () => _handleDownloadPdf(context),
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
                          HGapPx(12),
                          Expanded(
                            child: SizedBox(
                              height: r.rh(54),
                              child: ElevatedButton(
                                key: const Key('shop_qr_share'),
                                onPressed: () => _handleShare(context),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.brandOrange,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      r.rw(14),
                                    ),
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
                          ),
                        ],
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

class _ShopQrCard extends StatelessWidget {
  const _ShopQrCard({required this.shopQr});

  final ShopQr shopQr;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final qrSize = r.rw(220);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(r.rw(28), r.rh(28), r.rw(28), r.rh(32)),
      decoration: BoxDecoration(
        color: AppColors.vendorDark,
        borderRadius: BorderRadius.circular(r.rw(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'nazdikwala',
            style: GoogleFonts.inter(
              fontSize: r.sp(20),
              fontWeight: FontWeight.w600,
              color: Colors.white,
              letterSpacing: -0.2,
            ),
          ),
          VGapPx(22),
          Container(
            width: qrSize,
            height: qrSize,
            padding: EdgeInsets.all(r.rw(12)),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(r.rw(8)),
            ),
            child: QrImageView(
              key: const Key('shop_qr_image'),
              data: shopQr.qrPayload,
              version: QrVersions.auto,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: AppColors.vendorDark,
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: AppColors.vendorDark,
              ),
            ),
          ),
          VGapPx(22),
          Text(
            shopQr.shopName,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: r.sp(18),
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          VGapPx(14),
          Text(
            'SHOP ID',
            style: GoogleFonts.inter(
              fontSize: r.sp(11),
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: AppColors.vendorDarkTextMuted,
            ),
          ),
          VGapPx(6),
          Text(
            shopQr.shopId,
            key: const Key('shop_qr_shop_id'),
            style: GoogleFonts.inter(
              fontSize: r.sp(22),
              fontWeight: FontWeight.w800,
              color: AppColors.brandOrange,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
