import 'dart:io';
import 'dart:ui' show Offset, Size;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../../core/media/image_crop_spec.dart';
import '../../../core/media/picked_image.dart';
export '../../../core/media/picked_image.dart';

enum ShopPhotoPickSource { camera, gallery }

/// Platform image pick + square crop helpers — wrapped for tests.
abstract class ShopPhotoPickerService {
  Future<String?> pickImage(ShopPhotoPickSource source);

  /// Writes a new temp JPEG rotated 90° clockwise from [sourcePath].
  Future<String> rotateClockwise(String sourcePath);

  /// Crops to [spec] from [sourcePath].
  ///
  /// [scale] and [focalOffset] describe how the source is positioned inside the
  /// viewport of [viewportSize] (same coordinate space as the crop UI).
  Future<String> cropToSpec({
    required String sourcePath,
    required double scale,
    required Offset focalOffset,
    required Size viewportSize,
    required ImageCropSpec spec,
  });

  /// Crops a square matching [ShopPanelImage.aspectRatio] from [sourcePath].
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
      throw StateError('Could not decode this photo');
    }
    final rotated = img.copyRotate(decoded, angle: 90);
    return writeTempJpeg(rotated);
  }

  @override
  Future<String> cropToSpec({
    required String sourcePath,
    required double scale,
    required Offset focalOffset,
    required Size viewportSize,
    required ImageCropSpec spec,
  }) async {
    final bytes = await File(sourcePath).readAsBytes();
    final working = img.decodeImage(bytes);
    if (working == null) {
      throw StateError('Could not decode this photo');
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

    final cropW = (viewportSize.width / displayScale).clamp(
      1.0,
      working.width.toDouble(),
    );
    final cropH = (viewportSize.height / displayScale).clamp(
      1.0,
      working.height.toDouble(),
    );

    final center = Offset(viewportSize.width / 2, viewportSize.height / 2);
    final imageCenter = Offset(
      (center.dx - origin.dx) / displayScale,
      (center.dy - origin.dy) / displayScale,
    );

    final left = (imageCenter.dx - cropW / 2).clamp(
      0.0,
      working.width - cropW,
    );
    final top = (imageCenter.dy - cropH / 2).clamp(
      0.0,
      working.height - cropH,
    );

    final cropped = img.copyCrop(
      working,
      x: left.round(),
      y: top.round(),
      width: cropW.round(),
      height: cropH.round(),
    );

    final exported = img.copyResize(
      cropped,
      width: spec.exportWidthPx,
      height: spec.exportHeightPx,
      interpolation: img.Interpolation.cubic,
    );

    return writeTempJpeg(exported);
  }

  @override
  Future<String> cropToShopPanel({
    required String sourcePath,
    required double scale,
    required Offset focalOffset,
    required Size viewportSize,
  }) {
    return cropToSpec(
      sourcePath: sourcePath,
      scale: scale,
      focalOffset: focalOffset,
      viewportSize: viewportSize,
      spec: ImageCropSpec.shopPanel,
    );
  }
}

final shopPhotoPickerServiceProvider = Provider<ShopPhotoPickerService>((ref) {
  return ImagePickerShopPhotoService();
});
