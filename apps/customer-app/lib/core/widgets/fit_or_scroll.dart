import 'dart:math' as math;

/// Width of each item in a horizontal row. Items that fit share the whole
/// width; otherwise the row scrolls with half of the next item showing.
double fitOrScrollItemWidth({
  required double available,
  required int count,
  required double minItemWidth,
  double gap = 0,
}) {
  if (count <= 0) return 0;
  if (count * minItemWidth + (count - 1) * gap <= available) {
    return (available - (count - 1) * gap) / count;
  }
  final visible = math.max(
    1,
    ((available - minItemWidth / 2) / (minItemWidth + gap)).floor(),
  );
  return (available - visible * gap) / (visible + 0.5);
}
