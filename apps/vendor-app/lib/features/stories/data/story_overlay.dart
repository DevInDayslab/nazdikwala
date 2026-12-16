import 'package:flutter/material.dart';

/// Colours free text can take.
const overlayColors = <Color>[
  Colors.white,
  Color(0xFF111111),
  Color(0xFFFFD43B),
  Color(0xFFFF7A1A),
  Color(0xFF4DABF7),
  Color(0xFF69DB7C),
  Color(0xFFFF6B9A),
];

/// Text on a story. [x] and [y] are its centre as a fraction of the story's
/// width and height, so it lands in the same place on every screen.
class StoryOverlay {
  const StoryOverlay({
    required this.text,
    this.x = 0.5,
    this.y = 0.5,
    this.scale = 1,
    this.rotation = 0,
    this.color = Colors.white,
  });

  final String text;
  final double x;
  final double y;
  final double scale;
  final double rotation;
  final Color color;

  StoryOverlay copyWith({
    String? text,
    double? x,
    double? y,
    double? scale,
    double? rotation,
    Color? color,
  }) => StoryOverlay(
    text: text ?? this.text,
    x: x ?? this.x,
    y: y ?? this.y,
    scale: scale ?? this.scale,
    rotation: rotation ?? this.rotation,
    color: color ?? this.color,
  );

  Map<String, dynamic> toJson() => {
    'text': text,
    'x': double.parse(x.clamp(0, 1).toStringAsFixed(4)),
    'y': double.parse(y.clamp(0, 1).toStringAsFixed(4)),
    'scale': double.parse(scale.clamp(0.4, 6).toStringAsFixed(3)),
    'rotation': double.parse(rotation.clamp(-7, 7).toStringAsFixed(4)),
    'color':
        '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
  };
}

/// Text size at scale 1, as a fraction of the story's width.
const overlayBaseFontFraction = 0.075;
