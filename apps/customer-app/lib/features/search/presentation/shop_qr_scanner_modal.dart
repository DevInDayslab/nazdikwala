import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../home/presentation/widgets/home_card_image.dart';
import '../../shops/data/shops_models.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../visual_search/presentation/widgets/camera_scan_chrome.dart';
import '../data/shop_qr_lookup.dart';
import '../data/shop_qr_parser.dart';

class ShopQrScannerModal extends ConsumerStatefulWidget {
  const ShopQrScannerModal({super.key});

  static Future<void> show(BuildContext context) async {
    final shopId = await Navigator.of(context, rootNavigator: true)
        .push<String>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => const ShopQrScannerModal(),
          ),
        );
    if (!context.mounted || shopId == null) return;
    openShopDetail(context, shopId);
  }

  @override
  ConsumerState<ShopQrScannerModal> createState() => _ShopQrScannerModalState();
}

class _ShopQrScannerModalState extends ConsumerState<ShopQrScannerModal> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    formats: const [BarcodeFormat.qrCode],
  );

  bool _handlingScan = false;
  String? _errorMessage;
  ShopItem? _foundShop;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleFlash() async {
    try {
      await _controller.toggleTorch();
      if (mounted) setState(() {});
    } catch (_) {
      // Some devices do not support torch on the active camera.
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handlingScan) return;

    final raw = capture.barcodes
        .map((barcode) => barcode.rawValue)
        .whereType<String>()
        .firstWhere((value) => value.trim().isNotEmpty, orElse: () => '');
    if (raw.isEmpty) return;

    _handlingScan = true;
    await _controller.pause();

    final shopId = shopIdFromQrPayload(raw);
    ShopItem? shop;
    if (shopId != null) {
      try {
        final coords = ref.read(currentCoordinatesProvider);
        shop = await resolveShopFromQrId(
          shopId: shopId,
          repository: ref.read(discoveryRepositoryProvider),
          lat: coords.latitude,
          lng: coords.longitude,
        );
      } on ApiException {
        shop = null;
      }
    }

    if (!mounted) return;

    if (shop == null) {
      setState(() {
        _foundShop = null;
        _errorMessage = 'This QR is not a Nazdikwala shop.';
      });
      await Future<void>.delayed(const Duration(milliseconds: 1600));
      if (!mounted) return;
      setState(() => _errorMessage = null);
      _handlingScan = false;
      await _controller.start();
      return;
    }

    setState(() {
      _errorMessage = null;
      _foundShop = shop;
    });
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Navigator.of(context).pop(shop.id);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final torchOn = _controller.value.torchState == TorchState.on;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            fit: BoxFit.cover,
            onDetect: _onDetect,
            errorBuilder: (context, error) {
              return _ScannerError(
                message:
                    error.errorCode == MobileScannerErrorCode.permissionDenied
                    ? 'Camera permission is required to scan shop QR codes.'
                    : 'Could not open the QR scanner. Please try again.',
                showSettings:
                    error.errorCode == MobileScannerErrorCode.permissionDenied,
              );
            },
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.center,
              child: CameraScanFrame(size: r.rw(220)),
            ),
          ),
          CameraScanTopControls(
            flashOn: torchOn,
            onClose: () => Navigator.of(context).pop(),
            onToggleFlash: _toggleFlash,
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: _QrBottomSheet(
              shop: _foundShop,
              errorMessage: _errorMessage,
            ),
          ),
        ],
      ),
    );
  }
}

class _QrBottomSheet extends StatelessWidget {
  const _QrBottomSheet({this.shop, this.errorMessage});

  final ShopItem? shop;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final found = shop != null;
    final hasError = errorMessage != null;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: r.rw(20),
            offset: Offset(0, -r.rh(4)),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            r.screenPadding.left,
            r.rh(18),
            r.screenPadding.right,
            r.rh(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CameraScanStatusDot(),
                  HGapPx(8),
                  Expanded(
                    child: Text(
                      found
                          ? 'Shop found'
                          : hasError
                          ? 'QR not recognised'
                          : 'Scan shop QR',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              VGapPx(14),
              Text(
                found
                    ? 'Opening ${shop!.name} on Nazdikwala'
                    : hasError
                    ? errorMessage!
                    : 'Scan any shop QR and find them on Nazdikwala',
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w400,
                  color: AppColors.textMuted,
                ),
              ),
              VGapPx(12),
              if (found) _ShopResultCard(shop: shop!) else const _QrHintCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _QrHintCard extends StatelessWidget {
  const _QrHintCard();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(12)),
      decoration: BoxDecoration(
        color: AppColors.homeBg,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          Container(
            width: r.rw(52),
            height: r.rw(52),
            decoration: BoxDecoration(
              color: AppColors.brandOrange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(r.radiusSm),
            ),
            child: Icon(
              LucideIcons.qrCode,
              size: r.sp(24),
              color: AppColors.brandOrange,
            ),
          ),
          HGapPx(12),
          Expanded(
            child: Text(
              'Align the shop QR inside the orange frame',
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopResultCard extends StatelessWidget {
  const _ShopResultCard({required this.shop});

  final ShopItem shop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final meta = [
      if (shop.rating != null) '${shop.rating!.toStringAsFixed(1)}★',
      if (shop.distance != null) shop.distance!,
      if (shop.category != null) shop.category!,
    ].join(' · ');

    return Container(
      padding: EdgeInsets.all(r.rw(10)),
      decoration: BoxDecoration(
        color: AppColors.homeBg,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          HomeCardImage(
            width: r.rw(52),
            height: r.rw(52),
            imageColor: shop.imageColor,
            placeholderIcon: shop.placeholderIcon,
            imageUrl: shop.imageUrl,
            borderRadius: BorderRadius.circular(r.radiusSm),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shop.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (meta.isNotEmpty) ...[
                  VGapPx(4),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerError extends StatelessWidget {
  const _ScannerError({required this.message, required this.showSettings});

  final String message;
  final bool showSettings;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return ColoredBox(
      color: const Color(0xFF1F2937),
      child: Center(
        child: Padding(
          padding: r.screenPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.scanLine, size: r.sp(40), color: Colors.white70),
              VGapPx(12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  color: Colors.white,
                ),
              ),
              VGapPx(16),
              if (showSettings)
                TextButton(
                  onPressed: openAppSettings,
                  child: const Text('Open Settings'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
