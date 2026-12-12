import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';

/// The default loading state: a spinning orange double ring, centred in
/// whatever space it is given.
class AppLoader extends StatefulWidget {
  const AppLoader({super.key});

  @override
  State<AppLoader> createState() => _AppLoaderState();
}

class _AppLoaderState extends State<AppLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _turn.repeat();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(r.rw(24)),
        child: Semantics(
          label: 'Loading',
          child: RotationTransition(
            turns: _turn,
            child: CustomPaint(
              size: Size.square(r.rw(36)),
              painter: const _RingPainter(),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.09;
    final paint = Paint()
      ..color = AppColors.brandOrange
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final outer = (Offset.zero & size).deflate(stroke / 2);
    canvas
      ..drawArc(outer, math.pi * 0.6, math.pi * 1.7, false, paint)
      ..drawArc(
        outer.deflate(stroke * 2),
        -math.pi * 0.45,
        math.pi * 0.55,
        false,
        paint,
      );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => false;
}
