/// Product photo geometry shared with the customer app catalogue tiles.
///
/// Customer reference: catalogue product cards in
/// `apps/customer-app/.../shop_catalogue_widgets.dart` use `aspectRatio: 1`.
abstract final class CatalogProductPanelImage {
  static const double aspectRatio = 1;

  /// Square export for vendor catalogue uploads.
  static const int exportSizePx = 1024;
}
