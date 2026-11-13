String? shopIdFromQrPayload(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return null;

  final uri = Uri.tryParse(value);
  if (uri != null && (uri.hasScheme || uri.path.contains('/'))) {
    final segments = [
      ...uri.pathSegments.where((segment) => segment.isNotEmpty),
    ];
    final shopsIndex = segments.lastIndexOf('shops');
    if (shopsIndex != -1 && shopsIndex + 1 < segments.length) {
      return Uri.decodeComponent(segments[shopsIndex + 1]);
    }
    final host = uri.host.toLowerCase();
    // ponytail: legacy QR hosts kept until printed codes are rotated
    if ((host.contains('gloxal') || host.contains('nazdikwala')) &&
        segments.isNotEmpty) {
      return Uri.decodeComponent(segments.last);
    }
  }

  return value;
}
