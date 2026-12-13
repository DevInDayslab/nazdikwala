import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/primary_button.dart';
import '../../home/presentation/widgets/home_card_image.dart';
import '../../search/presentation/shop_qr_scanner_modal.dart';
import '../data/visual_search_repository.dart';
import 'widgets/camera_scan_chrome.dart';

class VisualSearchCameraModal extends ConsumerStatefulWidget {
  const VisualSearchCameraModal({super.key});

  static Future<void> show(BuildContext context) async {
    final scanQr = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const VisualSearchCameraModal(),
      ),
    );
    // Opened after this one closes, so only one screen holds the camera.
    if (scanQr == true && context.mounted) {
      await ShopQrScannerModal.show(context);
    }
  }

  @override
  ConsumerState<VisualSearchCameraModal> createState() =>
      _VisualSearchCameraModalState();
}

class _VisualSearchCameraModalState
    extends ConsumerState<VisualSearchCameraModal>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _initializing = true;
  bool _searching = false;
  String? _errorMessage;
  VisualSearchResult? _result;
  bool _flashOn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  Future<void> _initCamera() async {
    setState(() {
      _initializing = true;
      _errorMessage = null;
    });

    final permission = await Permission.camera.request();
    if (!permission.isGranted) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _errorMessage = 'Camera permission is required for visual search.';
      });
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _initializing = false;
          _errorMessage = 'No camera found on this device.';
        });
        return;
      }

      final camera = cameras.firstWhere(
        (item) => item.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final previous = _controller;
      _controller = null;
      await previous?.dispose();

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _flashOn = false;
        _initializing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _errorMessage = 'Could not open the camera. Please try again.';
      });
    }
  }

  /// The QR scanner needs the camera, so it has to be fully released first;
  /// releasing it in [dispose] runs too late and leaves the scanner frozen.
  Future<void> _openQrScanner() async {
    final controller = _controller;
    if (_initializing) return;
    setState(() => _controller = null);
    try {
      await controller?.dispose();
    } on Object catch (_) {}
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    final nextFlashOn = !_flashOn;
    try {
      await controller.setFlashMode(
        nextFlashOn ? FlashMode.torch : FlashMode.off,
      );
      if (mounted) {
        setState(() => _flashOn = nextFlashOn);
      }
    } catch (_) {}
  }

  Future<void> _captureAndIdentify() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _searching) {
      return;
    }
    try {
      final file = await controller.takePicture();
      final bytes = await File(file.path).readAsBytes();
      await _identifyBytes(bytes, 'image/jpeg');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _messageFor(error);
        _searching = false;
      });
    }
  }

  Future<void> _pickFromGallery() async {
    if (_searching) return;
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    final bytes = await image.readAsBytes();
    final contentType =
        image.mimeType ??
        (image.path.toLowerCase().endsWith('.png')
            ? 'image/png'
            : 'image/jpeg');
    await _identifyBytes(bytes, contentType);
  }

  Future<void> _identifyBytes(List<int> bytes, String contentType) async {
    setState(() {
      _searching = true;
      _errorMessage = null;
      _result = null;
    });

    try {
      final coords = ref.read(currentCoordinatesProvider);
      final repository = ref.read(visualSearchRepositoryProvider);
      final assetId = await repository.uploadImage(
        bytes: bytes,
        contentType: contentType,
      );
      final result = await repository.identify(
        imageAssetId: assetId,
        lat: coords.latitude,
        lng: coords.longitude,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _searching = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _errorMessage = _messageFor(error);
      });
    }
  }

  String _messageFor(Object error) {
    if (error is ApiException) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      controller.dispose();
      if (mounted) {
        setState(() {
          _controller = null;
          _flashOn = false;
        });
      } else {
        _controller = null;
        _flashOn = false;
      }
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _CameraBackground(
            controller: _controller,
            initializing: _initializing,
            errorMessage: _searching ? null : _errorMessage,
            onRetry: _initCamera,
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.center,
              child: CameraScanFrame(size: r.rw(220)),
            ),
          ),
          CameraScanTopControls(
            flashOn: _flashOn,
            onClose: () => Navigator.of(context).pop(),
            onToggleFlash: _toggleFlash,
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: r.rh(8)),
                child: FilledButton.icon(
                  key: const Key('visual-search-scan-qr'),
                  onPressed: _openQrScanner,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 40),
                  ),
                  icon: const Icon(LucideIcons.qrCode, size: 18),
                  label: const Text('Scan shop QR'),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: _ResultsSheet(
              searching: _searching,
              errorMessage: _errorMessage,
              result: _result,
              onCapture: _captureAndIdentify,
              onGallery: _pickFromGallery,
              onOpenProduct: (match) {
                Navigator.of(context).pop();
                context.push(AppRoutes.productDetailPath(match.productId));
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultsSheet extends StatelessWidget {
  const _ResultsSheet({
    required this.searching,
    required this.errorMessage,
    required this.result,
    required this.onCapture,
    required this.onGallery,
    required this.onOpenProduct,
  });

  final bool searching;
  final String? errorMessage;
  final VisualSearchResult? result;
  final VoidCallback onCapture;
  final VoidCallback onGallery;
  final ValueChanged<VisualSearchMatch> onOpenProduct;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final matches = result?.matches ?? const <VisualSearchMatch>[];
    final empty = result != null && matches.isEmpty && !searching;
    final caption = searching
        ? 'Identifying this photo…'
        : empty
        ? (result?.message ?? 'No nearby in-stock matches.')
        : matches.isEmpty
        ? 'Take a photo or choose one from your gallery.'
        : 'Nearby in-stock matches';

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: r.rh(320)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            r.screenPadding.left,
            r.rh(16),
            r.screenPadding.right,
            r.rh(12),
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
                      searching ? 'Identifying product…' : 'Visual search',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              VGapPx(8),
              Text(
                caption,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  color: AppColors.textMuted,
                ),
              ),
              if (errorMessage != null && !searching) ...[
                VGapPx(8),
                Text(
                  errorMessage!,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    color: AppColors.error,
                  ),
                ),
              ],
              if (searching) ...[
                VGapPx(16),
                const Center(child: CircularProgressIndicator()),
              ] else if (matches.isNotEmpty) ...[
                VGapPx(12),
                SizedBox(
                  height: r.rh(88),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: matches.length,
                    separatorBuilder: (_, _) => HGapPx(10),
                    itemBuilder: (context, index) {
                      final match = matches[index];
                      return InkWell(
                        onTap: () => onOpenProduct(match),
                        child: SizedBox(
                          width: r.rw(220),
                          child: Row(
                            children: [
                              HomeCardImage(
                                width: r.rw(52),
                                height: r.rw(52),
                                imageColor: AppColors.homeNavy,
                                placeholderIcon: LucideIcons.package,
                                imageUrl: match.imageUrl,
                                borderRadius: BorderRadius.circular(r.radiusSm),
                              ),
                              HGapPx(10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      match.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.figtree(
                                        fontSize: r.sp(13),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (match.isSponsored) ...[
                                      VGapPx(2),
                                      Text(
                                        'Sponsored',
                                        style: GoogleFonts.figtree(
                                          fontSize: r.sp(10),
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.searchChipText,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              VGapPx(14),
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      label: 'Capture',
                      leadingIcon: LucideIcons.camera,
                      pill: true,
                      onPressed: searching ? null : onCapture,
                    ),
                  ),
                  HGapPx(10),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Gallery',
                      leadingIcon: LucideIcons.image,
                      pill: true,
                      outlined: true,
                      onPressed: searching ? null : onGallery,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraBackground extends StatelessWidget {
  const _CameraBackground({
    required this.controller,
    required this.initializing,
    required this.errorMessage,
    required this.onRetry,
  });

  final CameraController? controller;
  final bool initializing;
  final String? errorMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    if (initializing) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.brandOrange),
        ),
      );
    }

    if (errorMessage != null && controller == null) {
      return ColoredBox(
        color: const Color(0xFF1F2937),
        child: Center(
          child: Padding(
            padding: r.screenPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.cameraOff,
                  size: r.sp(40),
                  color: Colors.white70,
                ),
                VGapPx(12),
                Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    color: Colors.white,
                  ),
                ),
                VGapPx(16),
                if (errorMessage!.contains('permission'))
                  TextButton(
                    onPressed: openAppSettings,
                    child: const Text('Open Settings'),
                  )
                else
                  TextButton(
                    onPressed: onRetry,
                    child: const Text('Try Again'),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    final activeController = controller;
    if (activeController == null || !activeController.value.isInitialized) {
      return const ColoredBox(color: Colors.black);
    }

    final previewSize = activeController.value.previewSize;
    if (previewSize == null) {
      return const ColoredBox(color: Colors.black);
    }

    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: previewSize.height,
            height: previewSize.width,
            child: CameraPreview(activeController),
          ),
        ),
      ),
    );
  }
}
