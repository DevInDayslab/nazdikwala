import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

/// Longest edge after import. Gallery photos are often 12MP+.
const int maxImportSidePx = 1920;

/// Reads [sourcePath], bakes EXIF, downscales, and writes a unique temp JPEG.
///
/// Android gallery picks often reuse a cache filename. [Image.file] caches by
/// path, so a reused name shows the previous bitmap — frequently a Recents
/// screenshot of this app.
Future<String> importPickedImage(
  String sourcePath, {
  int maxSide = maxImportSidePx,
  int quality = 90,
}) async {
  final bytes = await File(sourcePath).readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw StateError('Could not decode this photo');
  }
  return writeTempJpeg(limitMaxSide(decoded, maxSide), quality: quality);
}

img.Image limitMaxSide(img.Image image, int maxSide) {
  final oriented = img.bakeOrientation(image);
  final longest = math.max(oriented.width, oriented.height);
  if (longest <= maxSide) return oriented;
  if (oriented.width >= oriented.height) {
    return img.copyResize(
      oriented,
      width: maxSide,
      interpolation: img.Interpolation.linear,
    );
  }
  return img.copyResize(
    oriented,
    height: maxSide,
    interpolation: img.Interpolation.linear,
  );
}

Future<String> writeTempJpeg(img.Image image, {int quality = 90}) async {
  final outBytes = Uint8List.fromList(img.encodeJpg(image, quality: quality));
  final dir = await getTemporaryDirectory();
  final out = File(
    '${dir.path}/nw_picked_${DateTime.now().microsecondsSinceEpoch}.jpg',
  );
  await out.writeAsBytes(outBytes, flush: true);
  return out.path;
}

/// BoxFit.cover layout of the image inside [viewportSize].
Size coverFitSize({
  required double imageWidth,
  required double imageHeight,
  required Size viewportSize,
}) {
  final imageAspect = imageWidth / imageHeight;
  final viewportAspect = viewportSize.width / viewportSize.height;
  if (imageAspect > viewportAspect) {
    final height = viewportSize.height;
    return Size(height * imageAspect, height);
  }
  final width = viewportSize.width;
  return Size(width, width / imageAspect);
}
