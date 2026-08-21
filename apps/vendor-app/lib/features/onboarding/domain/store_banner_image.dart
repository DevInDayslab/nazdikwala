/// Wide store banner shown at the top of the customer-app shop page.
///
/// Customer reference: [ShopDetailHero] cover uses a full-width hero. Vendor
/// onboarding targets 1200×480 so the banner crops cleanly under `BoxFit.cover`.
abstract final class StoreBannerImage {
  static const int widthPx = 1200;
  static const int heightPx = 480;

  /// 1200 / 480
  static const double aspectRatio = widthPx / heightPx;

  static const int maxBytes = 5 * 1024 * 1024;

  static const String sizeHint = '1200 × 480 px · JPG or PNG · max 5 MB';
}
