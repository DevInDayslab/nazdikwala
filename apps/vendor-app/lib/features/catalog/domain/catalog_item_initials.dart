import 'package:flutter/material.dart';

/// Display initials for a catalogue product name (e.g. "Maggi 2-Min" → "M2").
String catalogItemInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final word = parts.first;
    final len = word.length >= 2 ? 2 : 1;
    return word.substring(0, len).toUpperCase();
  }
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

const _catalogGradientPalettes = <List<Color>>[
  [Color(0xFF6366F1), Color(0xFF8B5CF6)],
  [Color(0xFF0EA5E9), Color(0xFF06B6D4)],
  [Color(0xFF10B981), Color(0xFF14B8A6)],
  [Color(0xFFF59E0B), Color(0xFFF97316)],
  [Color(0xFFEC4899), Color(0xFFF43F5E)],
  [Color(0xFF64748B), Color(0xFF475569)],
];

LinearGradient catalogItemGradient(String seed) {
  final palette = _catalogGradientPalettes[seed.hashCode.abs() %
      _catalogGradientPalettes.length];
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: palette,
  );
}
