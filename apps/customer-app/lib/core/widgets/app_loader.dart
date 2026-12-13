import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';

/// The default loading state: a spinning orange double ring in the middle of
/// the screen, even when its parent starts below a header or runs off the
/// bottom.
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

    return _ScreenCentre(
      screenHeight: MediaQuery.sizeOf(context).height,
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

/// Fills its space like [Center], but draws the child at the screen's vertical
/// middle, as far as its own bounds allow.
class _ScreenCentre extends SingleChildRenderObjectWidget {
  const _ScreenCentre({required this.screenHeight, required super.child});

  final double screenHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderScreenCentre(screenHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderScreenCentre renderObject,
  ) => renderObject.screenHeight = screenHeight;
}

class _RenderScreenCentre extends RenderShiftedBox {
  _RenderScreenCentre(this._screenHeight) : super(null);

  double _screenHeight;
  set screenHeight(double value) {
    if (value == _screenHeight) return;
    _screenHeight = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child!
      ..layout(constraints.loosen(), parentUsesSize: true);
    // A scrolling list gives no height to centre in, which would pin the ring
    // to the top; take enough to reach the middle of the screen.
    size = constraints.constrain(
      Size(
        constraints.hasBoundedWidth ? double.infinity : child.size.width,
        constraints.hasBoundedHeight
            ? double.infinity
            : math.max(child.size.height, _screenHeight * 0.55),
      ),
    );
    (child.parentData! as BoxParentData).offset = Alignment.center.alongOffset(
      size - child.size as Offset,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child!;
    final centred = (child.parentData! as BoxParentData).offset;
    final top = localToGlobal(Offset.zero).dy;
    final room = math.max(0.0, size.height - child.size.height);
    final dy = (_screenHeight / 2 - top - child.size.height / 2).clamp(
      0.0,
      room,
    );
    context.paintChild(child, offset + Offset(centred.dx, dy));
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
