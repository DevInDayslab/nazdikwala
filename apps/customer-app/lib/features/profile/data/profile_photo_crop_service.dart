import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import '../../../core/media/picked_image.dart';
import '../domain/profile_image.dart';

class ProfilePhotoCropService {
  Future<String> rotateClockwise(String sourcePath) async {
    final bytes = await File(sourcePath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw StateError('Could not decode this photo');
    }
    final rotated = img.copyRotate(decoded, angle: 90);
    return writeTempJpeg(rotated);
  }

  Future<String> cropToProfile({
    required String sourcePath,
    required double scale,
    required Offset focalOffset,
    required Size viewportSize,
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

    final cropSide = (viewportSize.width / displayScale).clamp(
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
      width: ProfileImage.exportSizePx,
      height: ProfileImage.exportSizePx,
      interpolation: img.Interpolation.cubic,
    );

    return writeTempJpeg(exported);
  }
}

final profilePhotoCropServiceProvider = Provider<ProfilePhotoCropService>((
  ref,
) {
  return ProfilePhotoCropService();
});
