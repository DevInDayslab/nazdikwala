import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';

import 'banner_design.dart';

/// Saves the banner under [boundaryKey] as a 1170 x 480 PNG.
Future<String> exportBanner(GlobalKey boundaryKey, String? photoPath) async {
  final context = boundaryKey.currentContext!;
  if (photoPath != null) {
    await precacheImage(FileImage(File(photoPath)), context);
  }
  await GoogleFonts.pendingFonts();
  await WidgetsBinding.instance.endOfFrame;
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 1170 / bannerSize.width);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  final file = File(
    '${Directory.systemTemp.path}/banner_${DateTime.now().microsecondsSinceEpoch}.png',
  );
  await file.writeAsBytes(data!.buffer.asUint8List());
  return file.path;
}

/// The colour along a picture's top edge, and whether its corners are clear.
Future<({Color top, bool cutout})> readPicture(String path) async {
  final codec = await ui.instantiateImageCodec(
    await File(path).readAsBytes(),
    targetWidth: 60,
  );
  final image = (await codec.getNextFrame()).image;
  final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  final width = image.width;
  final height = image.height;
  image.dispose();
  codec.dispose();

  var r = 0, g = 0, b = 0;
  for (var x = 0; x < width; x++) {
    r += data.getUint8(x * 4);
    g += data.getUint8(x * 4 + 1);
    b += data.getUint8(x * 4 + 2);
  }
  final cutout = [
    0,
    width - 1,
    (height - 1) * width,
    height * width - 1,
  ].every((pixel) => data.getUint8(pixel * 4 + 3) == 0);
  return (
    top: Color.fromARGB(255, r ~/ width, g ~/ width, b ~/ width),
    cutout: cutout,
  );
}
