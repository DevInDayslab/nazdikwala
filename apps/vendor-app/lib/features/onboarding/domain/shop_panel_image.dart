/// Storefront photo geometry shared with the customer app shop panel.
///
/// Customer reference: [TopRatedShopCard] in
/// `apps/customer-app/.../shops_cards.dart` uses a square `imageSize × imageSize`
/// tile (`aspectRatio == 1`). Vendor onboarding crops to the same ratio so the
/// photo links cleanly into that panel (and other `BoxFit.cover` shop tiles).
abstract final class ShopPanelImage {
  /// Matches customer-app [TopRatedShopCard] square shop panel.
  static const double aspectRatio = 1;

  /// Export edge length for the cropped JPEG written during onboarding.
  static const int exportSizePx = 512;
}
