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
        Container(
          padding: EdgeInsets.fromLTRB(r.rw(24), r.rh(22), r.rw(24), r.rh(22)),
          decoration: BoxDecoration(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(r.radiusXl),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AppLogo(size: 28),
                  SizedBox(width: r.rw(8)),
                  Text(
                    'Gloxal',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(18),
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              VGapPx(14),
              Text(
                'Scan to visit this shop',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(17),
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              VGapPx(14),
              Container(
                padding: EdgeInsets.all(r.rw(12)),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(r.radiusLg),
                ),
                child: QrImageView(
                  key: const Key('shop_qr_image'),
                  data: shopQrLink(shop),
                  size: r.rw(200),
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: AppColors.navy,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: AppColors.navy,
                  ),
                ),
              ),
              VGapPx(14),
              Text(
                shop.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              if (code.isNotEmpty) ...[
                VGapPx(4),
                Text(
                  code,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: AppColors.brandOrange,
                  ),
                ),
              ],
            ],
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
