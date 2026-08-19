import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class CameraScanTopButton extends StatelessWidget {
  const CameraScanTopButton({
    super.key,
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

class CameraScanFrame extends StatelessWidget {
  const CameraScanFrame({super.key, required this.size});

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
      canvas.drawLine(
        Offset(0, stroke / 2),
        Offset(size.width, stroke / 2),
        paint,
      );
      canvas.drawLine(
        Offset(stroke / 2, 0),
        Offset(stroke / 2, size.height),
        paint,
      );
    }
    if (topRight) {
      canvas.drawLine(
        Offset(0, stroke / 2),
        Offset(size.width, stroke / 2),
        paint,
      );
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
      canvas.drawLine(
        Offset(stroke / 2, 0),
        Offset(stroke / 2, size.height),
        paint,
      );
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

class CameraScanStatusDot extends StatelessWidget {
  const CameraScanStatusDot({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      width: r.rw(8),
      height: r.rw(8),
      decoration: const BoxDecoration(
        color: AppColors.brandOrange,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Close and flash controls used by visual search and shop QR scanner.
class CameraScanTopControls extends StatelessWidget {
  const CameraScanTopControls({
    super.key,
    required this.flashOn,
    required this.onClose,
    required this.onToggleFlash,
  });

  final bool flashOn;
  final VoidCallback onClose;
  final VoidCallback onToggleFlash;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SafeArea(
      child: Stack(
        children: [
          Positioned(
            top: r.rh(8),
            left: r.rw(8),
            child: CameraScanTopButton(icon: LucideIcons.x, onTap: onClose),
          ),
          Positioned(
            top: r.rh(8),
            right: r.rw(8),
            child: CameraScanTopButton(
              icon: LucideIcons.zap,
              isActive: flashOn,
              onTap: onToggleFlash,
            ),
          ),
        ],
      ),
    );
  }
}
