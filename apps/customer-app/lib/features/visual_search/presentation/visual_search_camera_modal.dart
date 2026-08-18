import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../home/presentation/widgets/home_card_image.dart';
import '../data/visual_search_mock_data.dart';

class VisualSearchCameraModal extends StatefulWidget {
  const VisualSearchCameraModal({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const VisualSearchCameraModal(),
      ),
    );
  }

  @override
  State<VisualSearchCameraModal> createState() =>
      _VisualSearchCameraModalState();
}

class _VisualSearchCameraModalState extends State<VisualSearchCameraModal>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _flashOn = false;
  bool _initializing = true;
  String? _errorMessage;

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
    } catch (_) {
      // Some devices do not support torch on the active camera.
    }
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
    final shop = VisualSearchMockData.nearestShops.first;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _CameraBackground(
            controller: _controller,
            initializing: _initializing,
            errorMessage: _errorMessage,
            onRetry: _initCamera,
          ),
          SafeArea(
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.center,
                  child: _ScanFrame(size: r.rw(220)),
                ),
                Positioned(
                  top: r.rh(8),
                  left: r.rw(8),
                  child: _TopIconButton(
                    icon: LucideIcons.x,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ),
                Positioned(
                  top: r.rh(8),
                  right: r.rw(8),
                  child: _TopIconButton(
                    icon: LucideIcons.zap,
                    isActive: _flashOn,
                    onTap: _toggleFlash,
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(r.radiusXl),
                ),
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
                    r.rw(20),
                    r.rh(18),
                    r.rw(20),
                    r.rh(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: r.rw(8),
                            height: r.rw(8),
                            decoration: const BoxDecoration(
                              color: AppColors.brandOrange,
                              shape: BoxShape.circle,
                            ),
                          ),
                          HGapPx(8),
                          Text(
                            VisualSearchMockData.statusLabel,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(15),
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      VGapPx(14),
                      Text(
                        VisualSearchMockData.resultsCaption,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textMuted,
                        ),
                      ),
                      VGapPx(12),
                      Container(
                        padding: EdgeInsets.all(r.rw(10)),
                        decoration: BoxDecoration(
                          color: AppColors.homeBg,
                          borderRadius: BorderRadius.circular(r.radiusLg),
                          border: Border.all(
                            color: AppColors.border.withValues(alpha: 0.8),
                          ),
                        ),
                        child: Row(
                          children: [
                            HomeCardImage(
                              width: r.rw(52),
                              height: r.rw(52),
                              imageColor: AppColors.homeNavy,
                              placeholderIcon: LucideIcons.airVent,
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
                                  VGapPx(4),
                                  Text(
                                    '${shop.rating.toStringAsFixed(1)}★ · ${shop.distance} · ${shop.stockStatus}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: r.sp(12),
                                      fontWeight: FontWeight.w400,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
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

    if (errorMessage != null) {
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
                  style: GoogleFonts.inter(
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

class _TopIconButton extends StatelessWidget {
  const _TopIconButton({
    required this.icon,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.black.withValues(alpha: 0.28),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: r.rw(40),
          height: r.rw(40),
          child: Icon(
            icon,
            size: r.iconSm,
            color: isActive ? AppColors.brandOrange : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _ScanFrame extends StatelessWidget {
  const _ScanFrame({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final corner = r.rw(28);
    final stroke = r.rw(3.5);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          _CornerBracket(
            top: 0,
            left: 0,
            corner: corner,
            stroke: stroke,
            topLeft: true,
          ),
          _CornerBracket(
            top: 0,
            right: 0,
            corner: corner,
            stroke: stroke,
            topRight: true,
          ),
          _CornerBracket(
            bottom: 0,
            left: 0,
            corner: corner,
            stroke: stroke,
            bottomLeft: true,
          ),
          _CornerBracket(
            bottom: 0,
            right: 0,
            corner: corner,
            stroke: stroke,
            bottomRight: true,
          ),
        ],
      ),
    );
  }
}

class _CornerBracket extends StatelessWidget {
  const _CornerBracket({
    required this.corner,
    required this.stroke,
    this.top,
    this.bottom,
    this.left,
    this.right,
    this.topLeft = false,
    this.topRight = false,
    this.bottomLeft = false,
    this.bottomRight = false,
  });

  final double corner;
  final double stroke;
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final bool topLeft;
  final bool topRight;
  final bool bottomLeft;
  final bool bottomRight;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: SizedBox(
        width: corner,
        height: corner,
        child: CustomPaint(
          painter: _CornerPainter(
            stroke: stroke,
            topLeft: topLeft,
            topRight: topRight,
            bottomLeft: bottomLeft,
            bottomRight: bottomRight,
          ),
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  _CornerPainter({
    required this.stroke,
    required this.topLeft,
    required this.topRight,
    required this.bottomLeft,
    required this.bottomRight,
  });

  final double stroke;
  final bool topLeft;
  final bool topRight;
  final bool bottomLeft;
  final bool bottomRight;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.brandOrange
      ..strokeWidth = stroke
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (topLeft) {
      canvas.drawLine(Offset(0, stroke / 2), Offset(size.width, stroke / 2), paint);
      canvas.drawLine(Offset(stroke / 2, 0), Offset(stroke / 2, size.height), paint);
    }
    if (topRight) {
      canvas.drawLine(Offset(0, stroke / 2), Offset(size.width, stroke / 2), paint);
      canvas.drawLine(
        Offset(size.width - stroke / 2, 0),
        Offset(size.width - stroke / 2, size.height),
        paint,
      );
    }
    if (bottomLeft) {
      canvas.drawLine(
        Offset(0, size.height - stroke / 2),
        Offset(size.width, size.height - stroke / 2),
        paint,
      );
      canvas.drawLine(Offset(stroke / 2, 0), Offset(stroke / 2, size.height), paint);
    }
    if (bottomRight) {
      canvas.drawLine(
        Offset(0, size.height - stroke / 2),
        Offset(size.width, size.height - stroke / 2),
        paint,
      );
      canvas.drawLine(
        Offset(size.width - stroke / 2, 0),
        Offset(size.width - stroke / 2, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
