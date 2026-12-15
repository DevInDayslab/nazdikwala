import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_logo.dart';
import '../domain/shop_qr.dart';

/// The one Gloxal shop poster every shop prints. A fixed A4-shaped layout, so
/// it looks the same on screen, as a picture and as a PDF page.
class ShopPoster extends StatelessWidget {
  const ShopPoster({super.key, required this.shopQr});

  /// Logical size; A4 proportions (1 : 1.414).
  static const width = 360.0;
  static const height = 509.0;

  final ShopQr shopQr;

  /// Shrinks a one-line text instead of wrapping or overflowing.
  static Widget _fit(Widget child) =>
      FittedBox(fit: BoxFit.scaleDown, child: child);

  @override
  Widget build(BuildContext context) {
    // The poster is a fixed design: it must not grow with the phone's text size.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: _poster(),
    );
  }

  Widget _poster() {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.vendorDark),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 22),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AppLogo(size: 30),
                  const SizedBox(width: 8),
                  Text(
                    'Gloxal',
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _fit(
                Text(
                  'Scan to visit our shop',
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              _fit(
                Text(
                  'Browse products, chat and order on Gloxal',
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: AppColors.vendorDarkTextMuted,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: 200,
                height: 200,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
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
              const SizedBox(height: 12),
              Text(
                shopQr.shopName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'SHOP ID',
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  color: AppColors.vendorDarkTextMuted,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                shopQr.shopId,
                key: const Key('shop_qr_shop_id'),
                style: GoogleFonts.inter(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: AppColors.brandOrange,
                ),
              ),
              const Spacer(),
              _fit(
                Text(
                  'Get the Gloxal app · www.gloxal.com',
                  maxLines: 1,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: AppColors.vendorDarkTextMuted,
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
