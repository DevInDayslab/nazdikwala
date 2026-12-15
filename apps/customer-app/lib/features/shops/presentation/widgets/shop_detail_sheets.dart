import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/shops_models.dart';

/// Opens a rounded sheet with a grab handle, sized to its content.
Future<void> showShopDetailSheet(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final r = context.r;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
    ),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(r.rw(20), r.rh(10), r.rw(20), r.rh(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: r.rw(40),
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            VGapPx(16),
            builder(sheetContext),
          ],
        ),
      ),
    ),
  );
}

/// Shop avatar, name and Gloxal ID at the top of a sheet.
class ShopSheetHeader extends StatelessWidget {
  const ShopSheetHeader({super.key, required this.shop});

  final ShopItem shop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final subtitle = [
      if ((shop.category ?? '').isNotEmpty) shop.category!,
      if ((shop.locality ?? '').isNotEmpty) shop.locality!,
    ].join(' • ');

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(r.radiusMd),
          child: HomeCardImage(
            width: r.rw(48),
            height: r.rw(48),
            imageColor: shop.imageColor,
            placeholderIcon: shop.placeholderIcon,
            imageUrl: shop.imageUrl,
            borderRadius: BorderRadius.zero,
          ),
        ),
        HGapPx(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  text: shop.name,
                  children: [
                    if (shop.isVerified)
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: EdgeInsets.only(left: r.rw(4)),
                          child: Icon(
                            Icons.verified_rounded,
                            size: r.sp(15),
                            color: AppColors.promoGreen,
                          ),
                        ),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                VGapPx(2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One tappable row in a sheet: tinted icon, title, optional detail.
class ShopSheetAction extends StatelessWidget {
  const ShopSheetAction({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = destructive ? AppColors.error : AppColors.navy;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: r.rh(10), horizontal: 4),
          child: Row(
            children: [
              Container(
                width: r.rw(40),
                height: r.rw(40),
                decoration: BoxDecoration(
                  color: destructive
                      ? AppColors.error.withValues(alpha: 0.08)
                      : AppColors.navySoft,
                  borderRadius: BorderRadius.circular(r.radiusMd),
                ),
                child: Icon(icon, size: r.sp(18), color: color),
              ),
              HGapPx(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    if (subtitle != null) ...[
                      VGapPx(2),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: r.sp(18),
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The three-dot menu: shop header, then the actions that apply.
class ShopMoreSheet extends StatelessWidget {
  const ShopMoreSheet({
    super.key,
    required this.shop,
    required this.onShare,
    required this.onInfo,
    required this.onReport,
    this.onQr,
    this.onDirections,
    this.onCall,
  });

  final ShopItem shop;
  final VoidCallback onShare;
  final VoidCallback onInfo;
  final VoidCallback onReport;
  final VoidCallback? onQr;
  final VoidCallback? onDirections;
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final location = [
      if ((shop.address ?? '').isNotEmpty)
        shop.address!
      else if ((shop.locality ?? '').isNotEmpty)
        shop.locality!,
    ].join();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShopSheetHeader(shop: shop),
        VGapPx(14),
        const Divider(height: 1, color: AppColors.border),
        VGapPx(6),
        ShopSheetAction(
          icon: LucideIcons.share2,
          title: 'Share shop',
          subtitle: 'Send this shop to friends and family',
          onTap: onShare,
        ),
        if (onQr != null)
          ShopSheetAction(
            icon: LucideIcons.qrCode,
            title: 'Shop QR',
            subtitle: 'Scan to open this shop',
            onTap: onQr!,
          ),
        if (onDirections != null)
          ShopSheetAction(
            icon: LucideIcons.navigation,
            title: 'Directions',
            subtitle: location.isEmpty ? 'Open in Maps' : location,
            onTap: onDirections!,
          ),
        if (onCall != null)
          ShopSheetAction(
            icon: LucideIcons.phone,
            title: 'Call shop',
            subtitle: shop.phone,
            onTap: onCall!,
          ),
        ShopSheetAction(
          icon: LucideIcons.clock,
          title: 'Hours & shop ID',
          subtitle: shop.nazdikwalaId,
          onTap: onInfo,
        ),
        VGapPx(6),
        const Divider(height: 1, color: AppColors.border),
        VGapPx(6),
        ShopSheetAction(
          icon: LucideIcons.flag,
          title: 'Report issue',
          subtitle: 'Fraud, a fake listing or wrong details',
          destructive: true,
          onTap: onReport,
        ),
        VGapPx(r.rh(4)),
      ],
    );
  }
}

/// Hours, status and identifying details for a shop.
class ShopInfoSheet extends StatelessWidget {
  const ShopInfoSheet({super.key, required this.shop});

  final ShopItem shop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final (status, color) = shop.isBusy
        ? ('Busy • high demand', AppColors.warning)
        : shop.isOpen == true
        ? ('Open now', AppColors.promoGreen)
        : ('Closed • ${shop.reopenLabel}', AppColors.error);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShopSheetHeader(shop: shop),
        VGapPx(16),
        Container(
          padding: EdgeInsets.all(r.rw(14)),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(color: color.withValues(alpha: 0.16)),
          ),
          child: Row(
            children: [
              Container(
                width: r.rw(40),
                height: r.rw(40),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(LucideIcons.clock, size: r.sp(18), color: color),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    VGapPx(2),
                    Text(
                      'Today ${shop.hoursRange}',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        VGapPx(8),
        if (shop.nazdikwalaId != null)
          _InfoRow(
            icon: LucideIcons.hash,
            label: 'Gloxal ID',
            value: shop.nazdikwalaId!,
            trailing: _CopyButton(value: shop.nazdikwalaId!),
          ),
        if ((shop.category ?? '').isNotEmpty)
          _InfoRow(
            icon: LucideIcons.tag,
            label: 'Category',
            value: shop.category!,
          ),
        if ((shop.address ?? shop.locality ?? '').isNotEmpty)
          _InfoRow(
            icon: LucideIcons.mapPin,
            label: 'Address',
            value: shop.address ?? shop.locality!,
          ),
        _InfoRow(
          icon: shop.isVerified ? LucideIcons.badgeCheck : LucideIcons.shield,
          label: 'Verification',
          value: shop.isVerified ? 'Verified by Gloxal' : 'Not verified yet',
          valueColor: shop.isVerified ? AppColors.promoGreen : null,
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(vertical: r.rh(12)),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Icon(icon, size: r.sp(17), color: AppColors.textSecondary),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                VGapPx(2),
                Text(
                  value,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? AppColors.navy,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _CopyButton extends StatelessWidget {
  const _CopyButton({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return TextButton.icon(
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: value));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Shop ID copied'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      },
      icon: Icon(LucideIcons.copy, size: r.sp(15)),
      label: const Text('Copy'),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.navy,
        backgroundColor: AppColors.navySoft,
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.figtree(
          fontSize: r.sp(12),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
