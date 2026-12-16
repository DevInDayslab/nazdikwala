import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../domain/shop_qr.dart';

/// Turns the on-screen poster into a picture or an A4 PDF and hands it to the
/// system share sheet (Save to Files, Print, WhatsApp, …).
abstract final class ShopPosterExport {
  static Future<Uint8List> _png(GlobalKey boundaryKey) async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    // 360 logical px × 4 ≈ 1440 px wide: sharp enough to print on A4.
    final image = await boundary.toImage(pixelRatio: 4);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  static String _fileStem(ShopQr shopQr) => 'gloxal-shop-${shopQr.shopId}'
      .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '-');

  static Future<File> _write(String name, Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    return File('${dir.path}/$name').writeAsBytes(bytes, flush: true);
  }

  /// A full-page A4 PDF holding the poster.
  static Future<void> sharePdf(
    GlobalKey boundaryKey,
    ShopQr shopQr, {
    Rect? shareOrigin,
  }) async {
    final png = await _png(boundaryKey);
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.FullPage(
          ignoreMargins: true,
          child: pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.cover),
        ),
      ),
    );
    final file = await _write('${_fileStem(shopQr)}.pdf', await doc.save());
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: '${shopQr.shopName} · Gloxal shop QR',
        sharePositionOrigin: shareOrigin,
      ),
    );
  }

  /// The poster as a picture, with the shop link as text.
  static Future<void> shareImage(
    GlobalKey boundaryKey,
    ShopQr shopQr, {
    Rect? shareOrigin,
  }) async {
    final png = await _png(boundaryKey);
    final file = await _write('${_fileStem(shopQr)}.png', png);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: 'Visit ${shopQr.shopName} on Gloxal: ${shopQr.qrPayload}',
        sharePositionOrigin: shareOrigin,
      ),
    );
  }

  /// Saves the poster picture straight into the phone's photo gallery.
  static Future<void> saveToGallery(
    GlobalKey boundaryKey,
    ShopQr shopQr,
  ) async {
    final png = await _png(boundaryKey);
    await Gal.putImageBytes(png, name: _fileStem(shopQr));
  }
}
