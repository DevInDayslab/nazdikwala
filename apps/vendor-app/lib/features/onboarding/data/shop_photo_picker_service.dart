import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Size;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/shop_panel_image.dart';

enum ShopPhotoPickSource { camera, gallery }

/// Platform image pick + square crop helpers — wrapped for tests.
abstract class ShopPhotoPickerService {
  Future<String?> pickImage(ShopPhotoPickSource source);

  /// Writes a new temp JPEG rotated 90° clockwise from [sourcePath].
  Future<String> rotateClockwise(String sourcePath);

  /// Crops a square matching [ShopPanelImage.aspectRatio] from [sourcePath].
  ///
  /// [scale] and [focalOffset] describe how the source is positioned inside a
  /// square viewport of [viewportSize] (same coordinate space as the crop UI).
  Future<String> cropToShopPanel({
    required String sourcePath,
    required double scale,
    required Offset focalOffset,
    required Size viewportSize,
  });
}

class ImagePickerShopPhotoService implements ShopPhotoPickerService {
  ImagePickerShopPhotoService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Longest edge after import. Gallery photos are often 12MP+; decoding those
  /// twice on the banner screen blows memory and the raster cache then shows
  /// a stale frame (looks like other onboarding/login widgets in the slot).
  static const int maxImportSidePx = 1920;

  @override
  Future<String?> pickImage(ShopPhotoPickSource source) async {
    final file = await _picker.pickImage(
      source: source == ShopPhotoPickSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      // Skip native Bitmap recompress (`imageQuality` / maxWidth). On Android
      // that path can reuse the activity snapshot taken when the gallery
      // overlay opens, so the "photo" is a screenshot of this screen.
      requestFullMetadata: false,
    );
    if (file == null) return null;
    return importPickedImage(file.path);
  }

  @override
  Future<String> rotateClockwise(String sourcePath) async {
    final bytes = await File(sourcePath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw StateError('Could not decode shop photo');
    }
    final rotated = img.copyRotate(decoded, angle: 90);
    return writeTempJpeg(rotated);
  }

  @override
  Future<String> cropToShopPanel({
    required String sourcePath,
    required double scale,
    required Offset focalOffset,
    required Size viewportSize,
  }) async {
    final bytes = await File(sourcePath).readAsBytes();
    final working = img.decodeImage(bytes);
    if (working == null) {
      throw StateError('Could not decode shop photo');
    }

    final fitted = coverFitSize(
      imageWidth: working.width.toDouble(),
      imageHeight: working.height.toDouble(),
      viewportSize: viewportSize,
    );

    final displayWidth = fitted.width * scale;
    final displayHeight = fitted.height * scale;
    final displayScale = displayWidth / working.width;
    final origin = Offset(
      viewportSize.width / 2 - displayWidth / 2 + focalOffset.dx,
      viewportSize.height / 2 - displayHeight / 2 + focalOffset.dy,
    );

    final viewportCropSide = math.min(viewportSize.width, viewportSize.height);
    final cropSide = (viewportCropSide / displayScale).clamp(
      1.0,
      math.min(working.width, working.height).toDouble(),
    );

    final center = Offset(viewportSize.width / 2, viewportSize.height / 2);
    final imageCenter = Offset(
      (center.dx - origin.dx) / displayScale,
      (center.dy - origin.dy) / displayScale,
    );

    final left = (imageCenter.dx - cropSide / 2).clamp(
      0.0,
      working.width - cropSide,
    );
    final top = (imageCenter.dy - cropSide / 2).clamp(
      0.0,
      working.height - cropSide,
    );

    final cropped = img.copyCrop(
      working,
      x: left.round(),
      y: top.round(),
      width: cropSide.round(),
      height: cropSide.round(),
    );

    final exported = img.copyResize(
      cropped,
      width: ShopPanelImage.exportSizePx,
      height: ShopPanelImage.exportSizePx,
      interpolation: img.Interpolation.cubic,
    );

    return writeTempJpeg(exported);
  }
}

/// Reads [sourcePath], bakes EXIF, downscales, and writes a unique temp JPEG.
///
/// Android gallery picks often reuse a cache filename. [Image.file] caches by
/// path, so the banner then shows the previous bitmap — frequently a Recents
/// screenshot of this app, which looks like the UI "duplicated" itself.
Future<String> importPickedImage(String sourcePath) async {
  final bytes = await File(sourcePath).readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw StateError('Could not decode shop photo');
  }
  return writeTempJpeg(
    limitMaxSide(decoded, ImagePickerShopPhotoService.maxImportSidePx),
  );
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

Future<String> writeTempJpeg(img.Image image) async {
  final outBytes = Uint8List.fromList(img.encodeJpg(image, quality: 90));
  final dir = await getTemporaryDirectory();
  final out = File(
    '${dir.path}/shop_photo_${DateTime.now().microsecondsSinceEpoch}.jpg',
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

final shopPhotoPickerServiceProvider = Provider<ShopPhotoPickerService>((ref) {
  return ImagePickerShopPhotoService();
});
