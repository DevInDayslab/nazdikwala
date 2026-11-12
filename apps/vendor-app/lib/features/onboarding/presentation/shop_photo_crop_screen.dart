import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/media/image_crop_spec.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../data/shop_photo_picker_service.dart';

/// Fixed-aspect crop (zoom + pan) before upload — geometry from [ImageCropSpec].
class ShopPhotoCropScreen extends ConsumerStatefulWidget {
  const ShopPhotoCropScreen({
    super.key,
    required this.sourcePath,
    this.spec = ImageCropSpec.shopPanel,
  });

  final String sourcePath;
  final ImageCropSpec spec;

  @override
  ConsumerState<ShopPhotoCropScreen> createState() =>
      _ShopPhotoCropScreenState();
}

class _ShopPhotoCropScreenState extends ConsumerState<ShopPhotoCropScreen> {
  late String _workingPath;
  double _scale = 1;
  double _baseScale = 1;
  Offset _offset = Offset.zero;
  bool _saving = false;
  bool _rotating = false;
  Size? _imageSize;

  @override
  void initState() {
    super.initState();
    _workingPath = widget.sourcePath;
    _resolveImageSize(_workingPath);
  }

  Future<void> _resolveImageSize(String path) async {
    final bytes = await File(path).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    if (!mounted) return;
    setState(() {
      _imageSize = Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );
    });
    frame.image.dispose();
  }

  Future<void> _rotate() async {
    if (_saving || _rotating) return;
    setState(() => _rotating = true);
    try {
      final rotated = await ref
          .read(shopPhotoPickerServiceProvider)
          .rotateClockwise(_workingPath);
      if (!mounted) return;
      setState(() {
        _workingPath = rotated;
        _scale = 1;
        _baseScale = 1;
        _offset = Offset.zero;
        _imageSize = null;
        _rotating = false;
      });
      await _resolveImageSize(rotated);
    } catch (_) {
      if (!mounted) return;
      setState(() => _rotating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t rotate this photo.')),
      );
    }
  }

  Future<void> _save(Size viewportSize) async {
    if (_saving || _rotating) return;
    setState(() => _saving = true);
    try {
      final path = await ref.read(shopPhotoPickerServiceProvider).cropToSpec(
            sourcePath: _workingPath,
            scale: _scale,
            focalOffset: _offset,
            viewportSize: viewportSize,
            spec: widget.spec,
          );
      if (!mounted) return;
      Navigator.of(context).pop(path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t crop this photo. Try another.')),
      );
      setState(() => _saving = false);
    }
  }

  void _onScaleStart(ScaleStartDetails details) {
    _baseScale = _scale;
  }

  void _onScaleUpdate(ScaleUpdateDetails details, Size viewport) {
    setState(() {
      _scale = (_baseScale * details.scale).clamp(1.0, 4.0);
      _offset = _clampOffset(
        _offset + details.focalPointDelta,
        viewport: viewport,
      );
    });
  }

  Offset _clampOffset(Offset next, {required Size viewport}) {
    final imageSize = _imageSize;
    if (imageSize == null) return Offset.zero;

    final fitted = coverFitSize(
      imageWidth: imageSize.width,
      imageHeight: imageSize.height,
      viewportSize: viewport,
    );
    final displayW = fitted.width * _scale;
    final displayH = fitted.height * _scale;
    final maxDx = math.max(0.0, (displayW - viewport.width) / 2);
    final maxDy = math.max(0.0, (displayH - viewport.height) / 2);
    return Offset(next.dx.clamp(-maxDx, maxDx), next.dy.clamp(-maxDy, maxDy));
  }

  Size _viewportSize(BuildContext context) {
    final r = context.r;
    final width = MediaQuery.sizeOf(context).width - r.rw(48);
    final height = width / widget.spec.aspectRatio;
    final maxBody = MediaQuery.sizeOf(context).height * 0.55;
    if (height > maxBody) {
      final scaledH = maxBody;
      return Size(scaledH * widget.spec.aspectRatio, scaledH);
    }
    return Size(width, height);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final busy = _saving || _rotating;

    return Scaffold(
      backgroundColor: AppColors.vendorDark,
      appBar: AppBar(
        backgroundColor: AppColors.vendorDark,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.spec.title,
          style: GoogleFonts.inter(
            fontSize: r.sp(17),
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          key: const Key('shop_photo_crop_close'),
          icon: const Icon(Icons.close_rounded),
          onPressed: busy ? null : () => Navigator.of(context).pop(),
        ),
        actions: [
          TextButton(
            key: const Key('shop_photo_crop_use'),
            onPressed: busy ? null : () => _save(_viewportSize(context)),
            child: Text(
              'Use photo',
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w700,
                color: AppColors.brandOrange,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: r.rw(24)),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: widget.spec.aspectRatio,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final viewport = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        final fitted = _imageSize == null
                            ? null
                            : coverFitSize(
                                imageWidth: _imageSize!.width,
                                imageHeight: _imageSize!.height,
                                viewportSize: viewport,
                              );
                        return _CropViewport(
                          sourcePath: _workingPath,
                          scale: _scale,
                          offset: _offset,
                          coverFitSize: fitted,
                          mask: widget.spec.mask,
                          onScaleStart: _onScaleStart,
                          onScaleUpdate: (details) =>
                              _onScaleUpdate(details, viewport),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(24),
                r.rh(12),
                r.rw(24),
                r.rh(8),
              ),
              child: Text(
                widget.spec.hint,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12.5),
                  fontWeight: FontWeight.w400,
                  color: AppColors.vendorDarkTextMuted,
                  height: 1.35,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(24),
                r.rh(8),
                r.rw(24),
                r.rh(20),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('shop_photo_crop_rotate'),
                      onPressed: busy ? null : _rotate,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFF3A4560)),
                        padding: EdgeInsets.symmetric(vertical: r.rh(14)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(r.rw(12)),
                        ),
                      ),
                      icon: Icon(
                        Icons.rotate_90_degrees_cw_rounded,
                        size: r.sp(18),
                      ),
                      label: Text(
                        'Rotate',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  HGapPx(12),
                  Expanded(
                    child: ElevatedButton(
                      key: const Key('shop_photo_crop_confirm'),
                      onPressed: busy
                          ? null
                          : () => _save(_viewportSize(context)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandOrange,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.brandOrange
                            .withValues(alpha: 0.45),
                        elevation: 0,
                        padding: EdgeInsets.symmetric(vertical: r.rh(14)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(r.rw(12)),
                        ),
                      ),
                      child: _saving
                          ? SizedBox(
                              width: r.rw(20),
                              height: r.rw(20),
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Save crop',
                              style: GoogleFonts.inter(
                                fontSize: r.sp(14),
                                fontWeight: FontWeight.w700,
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
    );
  }
}

class _CropViewport extends StatelessWidget {
  const _CropViewport({
    required this.sourcePath,
    required this.scale,
    required this.offset,
    required this.coverFitSize,
    required this.mask,
    required this.onScaleStart,
    required this.onScaleUpdate,
  });

  final String sourcePath;
  final double scale;
  final Offset offset;
  final Size? coverFitSize;
  final ImageCropMask mask;
  final GestureScaleStartCallback onScaleStart;
  final GestureScaleUpdateCallback onScaleUpdate;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = r.rw(12);
    final child = DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFF1A2438)),
      child: GestureDetector(
        onScaleStart: onScaleStart,
        onScaleUpdate: onScaleUpdate,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (coverFitSize != null)
              Center(
                child: Transform.translate(
                  offset: offset,
                  child: Transform.scale(
                    scale: scale,
                    child: Image.file(
                      File(sourcePath),
                      key: ValueKey(sourcePath),
                      fit: BoxFit.cover,
                      width: coverFitSize!.width,
                      height: coverFitSize!.height,
                    ),
                  ),
                ),
              )
            else
              const Center(
                child: CircularProgressIndicator(
                  color: AppColors.brandOrange,
                ),
              ),
            IgnorePointer(
              child: CustomPaint(
                painter: switch (mask) {
                  ImageCropMask.circle => const _CircleGuidePainter(),
                  ImageCropMask.roundedSquare => _RoundedRectGuidePainter(
                      radius: radius,
                    ),
                  ImageCropMask.rectangle => const _RectGuidePainter(),
                },
              ),
            ),
          ],
        ),
      ),
    );

    return switch (mask) {
      ImageCropMask.circle => ClipOval(child: child),
      ImageCropMask.roundedSquare => ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: child,
        ),
      ImageCropMask.rectangle => ClipRect(child: child),
    };
  }
}

class _CircleGuidePainter extends CustomPainter {
  const _CircleGuidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.shortestSide / 2 - 1,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RoundedRectGuidePainter extends CustomPainter {
  const _RoundedRectGuidePainter({required this.radius});

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(radius)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _RoundedRectGuidePainter oldDelegate) {
    return oldDelegate.radius != radius;
  }
}

class _RectGuidePainter extends CustomPainter {
  const _RectGuidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect((Offset.zero & size).deflate(1), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
