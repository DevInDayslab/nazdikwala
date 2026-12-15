import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_logo.dart';
import '../domain/shop_qr.dart';

/// The one Gloxal shop card every shop shares and prints: a fixed 3:4 design
/// over the shared illustration, identical on screen, as a picture and in a PDF.
class ShopPoster extends StatelessWidget {
  const ShopPoster({super.key, required this.shopQr});

  /// Logical size; 3:4 like the illustration.
  static const width = 360.0;
  static const height = 480.0;

  static const _bg = 'assets/images/illustration/shop_card_bg.jpg';
  static const _navy = Color(0xFF020431);

  final ShopQr shopQr;

  static Widget _fit(Widget child) =>
      FittedBox(fit: BoxFit.scaleDown, child: child);

  @override
  Widget build(BuildContext context) {
    // Fixed design: it must not grow with the phone's text size.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: _navy),
            Image.asset(_bg, fit: BoxFit.cover, cacheWidth: 1086),
            // Logo + headline.
            Positioned(
              top: 22,
              left: 0,
              right: 0,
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
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Scan to visit this shop',
                    style: GoogleFonts.inter(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            // QR panel.
            Positioned(
              top: 108,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 160,
                  height: 160,
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brandOrange.withValues(alpha: 0.35),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: QrImageView(
                    key: const Key('shop_qr_image'),
                    data: shopQr.qrPayload,
                    version: QrVersions.auto,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: _navy,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: _navy,
                    ),
                  ),
                ),
              ),
            ),
            // Name + ID card.
            Positioned(
              top: 292,
              left: 36,
              right: 36,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.store,
                      color: AppColors.brandOrange,
                      size: 26,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            shopQr.shopName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.brandOrange,
                                width: 1.2,
                              ),
                            ),
                            child: _fit(
                              Text(
                                shopQr.shopId,
                                key: const Key('shop_qr_shop_id'),
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                  color: AppColors.brandOrange,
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
            ),
          ],
        ),
      ),
    );
  }
}
