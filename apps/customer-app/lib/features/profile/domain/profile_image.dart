/// Profile photo geometry used across the customer app (circular avatars).
///
/// Display references: `profile_widgets.dart`, chat headers, orders — all use
/// a square frame clipped to a circle (`BoxFit.cover`).
abstract final class ProfileImage {
  static const double aspectRatio = 1;

  /// Cropped JPEG edge length uploaded after the crop screen.
  static const int exportSizePx = 512;
}
