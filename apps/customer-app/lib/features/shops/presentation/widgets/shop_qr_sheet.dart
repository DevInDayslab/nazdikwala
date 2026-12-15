import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/utils/share_link.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../data/shops_models.dart';

/// The public short link the shop's QR holds, the same one Share uses.
String shopQrLink(ShopItem shop) =>
    ShareLinks.shop(shop.id, code: shop.nazdikwalaId);

/// The shop's Gloxal QR as a card: scan it to open the shop, or let a friend
/// scan it from this screen.
class ShopQrSheet extends StatelessWidget {
  const ShopQrSheet({super.key, required this.shop});

  final ShopItem shop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final code = (shop.nazdikwalaId ?? '').trim();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(r.radiusXl),
          child: AspectRatio(
            aspectRatio: 3 / 4,
            child: LayoutBuilder(
              builder: (context, c) {
                final u = c.maxWidth / 360;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: Color(0xFF020431)),
                    Image.asset(
                      'assets/images/illustration/shop_card_bg.jpg',
                      fit: BoxFit.cover,
                      cacheWidth: 1086,
                    ),
                    Positioned(
                      top: 22 * u,
                      left: 0,
                      right: 0,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppLogo(size: 30 * u),
                              SizedBox(width: 8 * u),
                              Text(
                                'Gloxal',
                                style: GoogleFonts.figtree(
                                  fontSize: 22 * u,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 10 * u),
                          Text(
                            'Scan to visit this shop',
                            style: GoogleFonts.figtree(
                              fontSize: 19 * u,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 108 * u,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          width: 160 * u,
                          height: 160 * u,
                          padding: EdgeInsets.all(9 * u),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14 * u),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.brandOrange.withValues(
                                  alpha: 0.35,
                                ),
                                blurRadius: 24 * u,
                              ),
                            ],
                          ),
                          child: QrImageView(
                            key: const Key('shop_qr_image'),
                            data: shopQrLink(shop),
                            backgroundColor: Colors.white,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: Color(0xFF020431),
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: Color(0xFF020431),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 292 * u,
                      left: 36 * u,
                      right: 36 * u,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14 * u,
                          vertical: 10 * u,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(16 * u),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.store,
                              color: AppColors.brandOrange,
                              size: 26 * u,
                            ),
                            SizedBox(width: 12 * u),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    shop.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.figtree(
                                      fontSize: 16 * u,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  if (code.isNotEmpty) ...[
                                    SizedBox(height: 6 * u),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10 * u,
                                        vertical: 3 * u,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          20 * u,
                                        ),
                                        border: Border.all(
                                          color: AppColors.brandOrange,
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Text(
                                        code,
                                        style: GoogleFonts.figtree(
                                          fontSize: 14 * u,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.4,
                                          color: AppColors.brandOrange,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        VGapPx(14),
        SizedBox(
          height: r.buttonHeight,
          child: FilledButton.icon(
            onPressed: () => shareLink(
              context,
              message: 'Check out ${shop.name} on Gloxal',
              link: shopQrLink(shop),
              imageUrl: shop.imageUrl,
            ),
            icon: Icon(LucideIcons.share2, size: r.sp(18)),
            label: Text(
              'Share shop link',
              style: GoogleFonts.figtree(
                fontSize: r.sp(15),
                fontWeight: FontWeight.w700,
              ),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
            ),
          ),
        ),
        VGapPx(4),
      ],
    );
  }
}
