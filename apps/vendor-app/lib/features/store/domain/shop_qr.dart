/// Shop QR poster data for the vendor Shareable Shop QR screen.
///
/// Local preview until shop profile / QR APIs are wired. [qrPayload] is what
/// customers scan; authoritative shop identity lives on the backend.
class ShopQr {
  const ShopQr({
    required this.shopName,
    required this.shopId,
    required this.qrPayload,
  });

  final String shopName;
  final String shopId;

  /// Encoded value for the QR image (shop deep link or public shop id).
  final String qrPayload;

  /// Builds a customer-app-compatible deep link for [shopId].
  static String payloadForShopId(String shopId) =>
      'https://nazdikwala.app/home/shops/$shopId';
}

/// Preview shop QR matching the Shop QR design mock.
abstract final class ShopQrPreviewData {
  static const shopName = 'Sharma General Store';
  static const shopId = 'NZK-48213';

  static final ShopQr mock = ShopQr(
    shopName: shopName,
    shopId: shopId,
    qrPayload: ShopQr.payloadForShopId(shopId),
  );
}
