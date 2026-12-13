import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:share_plus/share_plus.dart';

import '../network/api_url_resolver.dart';

/// Public pages that also open the app (App Links / Universal Links).
abstract final class ShareLinks {
  static const _host = 'https://www.gloxal.com';

  /// `gloxal.com/GX-SHARMA-543210`; the long form only without a shop code.
  static String shop(String shopId, {String? code}) => code == null
      ? '$_host/shops/$shopId'
      : '$_host/${Uri.encodeComponent(code)}';

  /// `gloxal.com/p/A7K9M2X4`; the long form only without a product code.
  static String product(String productId, {String? code}) =>
      code == null ? '$_host/products/$productId' : '$_host/p/$code';

  /// The in-app route for a short link's path, or null for any other path.
  static String? route(String path) {
    final shop = RegExp(r'^/((?:GX|NW)-[A-Za-z0-9-]+)/?$').firstMatch(path);
    if (shop != null) return '/shop-code/${shop[1]}';

    final product = RegExp(r'^/p/([A-Za-z0-9]{8})/?$').firstMatch(path);
    return product == null ? null : '/product-code/${product[1]}';
  }
}

/// Shares [message] and [link], with the picture attached when it can be
/// fetched.
Future<void> shareLink(
  BuildContext context, {
  required String message,
  required String link,
  String? imageUrl,
}) async {
  // Where iPad anchors the share popover.
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;

  XFile? image;
  final url = ApiUrlResolver.resolve(imageUrl);
  if (url != null && url.startsWith('http')) {
    try {
      final file = await DefaultCacheManager()
          .getSingleFile(url)
          .timeout(const Duration(seconds: 6));
      final png = url.split('?').first.toLowerCase().endsWith('.png');
      image = XFile(file.path, mimeType: png ? 'image/png' : 'image/jpeg');
    } on Object catch (_) {
      // The link still goes out without a picture.
    }
  }

  await SharePlus.instance.share(
    ShareParams(
      text: '$message\n$link',
      files: image == null ? null : [image],
      sharePositionOrigin: origin,
    ),
  );
}
