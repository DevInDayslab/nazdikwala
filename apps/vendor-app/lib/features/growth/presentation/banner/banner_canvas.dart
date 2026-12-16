import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'banner_design.dart';

/// Draws a template banner at [bannerSize]. The exported picture is exactly
/// this, so the phone's text size must not change it.
class BannerCanvas extends StatelessWidget {
  const BannerCanvas({
    super.key,
    required this.draft,
    this.template,
    this.color,
  });

  final BannerDraft draft;

  /// Overrides for the template picker's thumbnails.
  final BannerTemplate? template;
  final BannerColor? color;

  @override
  Widget build(BuildContext context) {
    final layout = template ?? draft.template;
    final palette = color ?? draft.color;
    final dark = Color.lerp(palette.base, Colors.black, 0.45)!;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: SizedBox.fromSize(
        size: bannerSize,
        child: ClipRect(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.7, -0.4),
                radius: 1.3,
                colors: [
                  Color.lerp(palette.base, Colors.white, 0.18)!,
                  palette.base,
                  dark,
                ],
                stops: const [0, 0.5, 1],
              ),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ..._art(layout, palette, dark),
                _words(layout, palette.accent, dark),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _photo({double? width, double? height, BoxFit fit = BoxFit.cover}) {
    final path = draft.photoPath;
    if (path == null) {
      return Container(
        width: width,
        height: height,
        color: Colors.white.withValues(alpha: 0.22),
        child: const Icon(Icons.add_a_photo_outlined, color: Colors.white),
      );
    }
    return Image.file(
      File(path),
      width: width,
      height: height,
      fit: fit,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => SizedBox(width: width, height: height),
    );
  }

  List<Widget> _art(BannerTemplate layout, BannerColor palette, Color dark) {
    final accent = palette.accent;
    switch (layout) {
      case BannerTemplate.spotlight:
        return [
          _ring(right: -55, top: -45, size: 250),
          _ring(right: -22, top: -12, size: 184),
          Positioned(
            right: 24,
            top: 18,
            child: _disc(124, Colors.white.withValues(alpha: 0.16)),
          ),
          Positioned(
            right: draft.cutout ? 22 : 32,
            top: draft.cutout ? 14 : 26,
            child: draft.cutout
                ? Transform.rotate(
                    angle: 0.12,
                    child: _photo(width: 128, height: 128, fit: BoxFit.contain),
                  )
                : ClipOval(child: _photo(width: 108, height: 108)),
          ),
          _spark(right: 150, top: 24, size: 12, color: accent),
          _spark(right: 18, top: 110, size: 9, color: accent),
        ];
      case BannerTemplate.showcase:
        return [
          Positioned(right: -54, top: -40, child: _disc(240, accent)),
          Positioned(
            right: -48,
            top: -34,
            child: ClipOval(child: _photo(width: 228, height: 228)),
          ),
        ];
      case BannerTemplate.offer:
        return [
          const Positioned.fill(child: CustomPaint(painter: _Sunburst())),
          Positioned(
            right: 24,
            top: 16,
            child: Transform.rotate(angle: 0.1, child: _card(128, 24)),
          ),
          _spark(right: 152, top: 18, size: 16, color: accent),
        ];
      case BannerTemplate.arch:
        return [
          const Positioned.fill(child: CustomPaint(painter: _Dots())),
          Positioned(
            right: 20,
            top: 14,
            child: Container(
              width: 148,
              height: 160,
              decoration: BoxDecoration(
                border: Border.all(color: accent, width: 2),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(74),
                ),
              ),
            ),
          ),
          Positioned(
            right: 28,
            bottom: 0,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(66),
              ),
              child: _photo(width: 132, height: 140),
            ),
          ),
          _spark(right: 160, top: 30, size: 12, color: accent),
        ];
      case BannerTemplate.coupon:
        return [
          Positioned(
            right: 18,
            top: 14,
            child: Transform.rotate(
              angle: -0.07,
              child: _coupon(palette.base, dark),
            ),
          ),
        ];
      case BannerTemplate.word:
        return [
          Positioned(
            left: 8,
            top: -16,
            child: Text(
              draft.shown(BannerField.word).toUpperCase(),
              softWrap: false,
              style: GoogleFonts.figtree(
                fontSize: 92,
                fontWeight: FontWeight.w900,
                letterSpacing: -4,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 1.5
                  ..color = Colors.white.withValues(alpha: 0.18),
              ),
            ),
          ),
          Positioned(
            right: -30,
            top: -30,
            child: Transform.rotate(
              angle: 0.24,
              child: Container(width: 180, height: 230, color: accent),
            ),
          ),
          Positioned(right: 18, top: 11, child: _card(138, 69)),
        ];
    }
  }

  /// The photo in a white frame with a shadow.
  Widget _card(double size, double radius) => Container(
    width: size,
    height: size,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(color: Colors.black38, blurRadius: 20, offset: Offset(0, 12)),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius - 4),
      child: _photo(),
    ),
  );

  Widget _coupon(Color notch, Color ink) => SizedBox(
    width: 144,
    height: 128,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                blurRadius: 22,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 72, child: _photo()),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _text(
                      draft.shown(BannerField.offer),
                      24,
                      ink,
                      FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(left: -8, top: 64, child: _disc(16, notch)),
        Positioned(right: -8, top: 64, child: _disc(16, notch)),
      ],
    ),
  );

  Widget _words(BannerTemplate layout, Color accent, Color ink) {
    Widget line(BannerField field, double size, Color color) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: _text(draft.shown(field), size, color, FontWeight.w900),
    );
    final subline = draft.text(BannerField.subline);
    return Positioned(
      left: 18,
      top: 0,
      bottom: 0,
      width: layout == BannerTemplate.showcase ? 186 : 204,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (layout.fields.contains(BannerField.kicker))
            _text(
              draft.shown(BannerField.kicker).toUpperCase(),
              10,
              accent,
              FontWeight.w800,
              spacing: 1.4,
            ),
          if (layout == BannerTemplate.offer)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: _text(
                draft.shown(BannerField.offer),
                60,
                accent,
                FontWeight.w900,
                spacing: -2,
                height: 1,
              ),
            )
          else ...[
            line(BannerField.line1, 25, Colors.white),
            if (draft.text(BannerField.line2).isNotEmpty ||
                draft.text(BannerField.line1).isEmpty)
              line(BannerField.line2, 25, accent),
          ],
          if (subline.isNotEmpty || draft.text(layout.required).isEmpty) ...[
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: _text(
                draft.shown(BannerField.subline),
                12,
                Colors.white.withValues(alpha: 0.9),
                FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: _text(
              '${draft.shown(BannerField.cta)}  →',
              12,
              ink,
              FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _text(
    String value,
    double size,
    Color color,
    FontWeight weight, {
    double spacing = 0,
    double height = 1.15,
  }) => Text(
    value,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: GoogleFonts.figtree(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: spacing,
      height: height,
    ),
  );

  Widget _ring({
    required double right,
    required double top,
    required double size,
  }) => Positioned(
    right: right,
    top: top,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
    ),
  );

  Widget _disc(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );

  Widget _spark({
    required double right,
    required double top,
    required double size,
    required Color color,
  }) => Positioned(
    right: right,
    top: top,
    child: CustomPaint(size: Size.square(size), painter: _Spark(color)),
  );
}

class _Spark extends CustomPainter {
  const _Spark(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final radius = i.isEven ? size.width / 2 : size.width / 7;
      final point = c + Offset.fromDirection(i * math.pi / 4, radius);
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Spark old) => old.color != color;
}

class _Sunburst extends CustomPainter {
  const _Sunburst();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: const Offset(60, 80), radius: 330);
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.07);
    const step = math.pi / 10;
    for (var i = 0; i < 20; i += 2) {
      canvas.drawArc(rect, i * step, step, true, paint);
    }
  }

  @override
  bool shouldRepaint(_Sunburst old) => false;
}

class _Dots extends CustomPainter {
  const _Dots();

  @override
  void paint(Canvas canvas, Size size) {
    for (var x = 8.0; x < size.width; x += 16) {
      for (var y = 8.0; y < size.height; y += 16) {
        canvas.drawCircle(
          Offset(x, y),
          1.4,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.18 * x / size.width),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Dots old) => false;
}
