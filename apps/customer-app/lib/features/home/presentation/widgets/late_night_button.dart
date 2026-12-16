import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';

/// The Late Night Deals button: a night sky with a rocking moon, twinkling
/// stars and an orange light sweeping round the rim.
class LateNightButton extends StatefulWidget {
  const LateNightButton({super.key, required this.size, this.onTap});

  final double size;
  final VoidCallback? onTap;

  @override
  State<LateNightButton> createState() => _LateNightButtonState();
}

class _LateNightButtonState extends State<LateNightButton>
    with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: Material(
          color: AppColors.navy,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: CustomPaint(
            painter: _NightSkyPainter(_loop),
            child: InkWell(
              key: const Key('home-late-night-pill'),
              customBorder: const CircleBorder(),
              onTap: widget.onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _loop,
                    builder: (context, child) => Transform.rotate(
                      angle: math.sin(_loop.value * 2 * math.pi) * 0.18,
                      child: child,
                    ),
                    child: Icon(
                      CupertinoIcons.moon_stars_fill,
                      size: r.sp(23),
                      color: Colors.white,
                    ),
                  ),
                  VGapPx(2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Late Night',
                      maxLines: 1,
                      style: AppText.caption(
                        context,
                        color: Colors.white,
                      ).copyWith(fontSize: r.sp(8.5)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NightSkyPainter extends CustomPainter {
  _NightSkyPainter(this.loop) : super(repaint: loop);

  final Animation<double> loop;

  /// Position (fraction of the button), radius and twinkle phase.
  static const _stars = [
    (0.22, 0.24, 1.3, 0.0),
    (0.78, 0.30, 1.0, 0.4),
    (0.16, 0.60, 0.9, 0.7),
    (0.84, 0.64, 1.2, 0.2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final star = Paint();
    for (final (x, y, radius, phase) in _stars) {
      final glow = (math.sin((loop.value * 2 + phase) * 2 * math.pi) + 1) / 2;
      star.color = Colors.white.withValues(alpha: 0.15 + glow * 0.75);
      canvas.drawCircle(Offset(x * size.width, y * size.height), radius, star);
    }

    final rect = (Offset.zero & size).deflate(1.5);
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..shader = SweepGradient(
          transform: GradientRotation(loop.value * 2 * math.pi),
          colors: [
            AppColors.brandOrange.withValues(alpha: 0),
            AppColors.brandOrange.withValues(alpha: 0),
            AppColors.brandOrange,
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_NightSkyPainter oldDelegate) => false;
}
