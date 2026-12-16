import '../../features/catalog/domain/catalog_product_panel_image.dart';
import '../../features/onboarding/domain/shop_panel_image.dart';
import '../../features/onboarding/domain/store_banner_image.dart';

enum ImageCropMask { circle, roundedSquare, rectangle }

/// Fixed aspect ratio + export size for a crop screen (matches customer display).
class ImageCropSpec {
  const ImageCropSpec({
    required this.aspectRatio,
    required this.exportWidthPx,
    required this.exportHeightPx,
    required this.title,
    required this.hint,
    this.mask = ImageCropMask.circle,
  });

  final double aspectRatio;
  final int exportWidthPx;
  final int exportHeightPx;
  final String title;
  final String hint;
  final ImageCropMask mask;

  static const shopPanel = ImageCropSpec(
    aspectRatio: ShopPanelImage.aspectRatio,
    exportWidthPx: ShopPanelImage.exportSizePx,
    exportHeightPx: ShopPanelImage.exportSizePx,
    title: 'Edit shop photo',
    hint:
        'Pinch to zoom · drag to position · matches customer shop panel (1:1)',
    mask: ImageCropMask.circle,
  );

  static const catalogProduct = ImageCropSpec(
    aspectRatio: CatalogProductPanelImage.aspectRatio,
    exportWidthPx: CatalogProductPanelImage.exportSizePx,
    exportHeightPx: CatalogProductPanelImage.exportSizePx,
    title: 'Edit product photo',
    hint:
        'Pinch to zoom · drag to position · matches customer catalogue tile (1:1)',
    mask: ImageCropMask.roundedSquare,
  );

  static const adPhoto = ImageCropSpec(
    aspectRatio: 1,
    exportWidthPx: 800,
    exportHeightPx: 800,
    title: 'Edit banner photo',
    hint: 'Pinch to zoom · drag to position',
    mask: ImageCropMask.roundedSquare,
  );

  static const adPoster = ImageCropSpec(
    aspectRatio: 1170 / 480,
    exportWidthPx: 1170,
    exportHeightPx: 480,
    title: 'Edit poster',
    hint: 'Pinch to zoom · drag to position · shown exactly like this',
    mask: ImageCropMask.rectangle,
  );

  /// Matches customer shop category tiles (1:1 circle, same as vendor web).
  static const catalogSection = ImageCropSpec(
    aspectRatio: 1,
    exportWidthPx: 512,
    exportHeightPx: 512,
    title: 'Edit section photo',
    hint:
        'Pinch to zoom · drag to position · matches customer catalogue categories (1:1)',
    mask: ImageCropMask.circle,
  );

  static const storeBanner = ImageCropSpec(
    aspectRatio: StoreBannerImage.aspectRatio,
    exportWidthPx: StoreBannerImage.widthPx,
    exportHeightPx: StoreBannerImage.heightPx,
    title: 'Edit shop banner',
    hint:
        'Pinch to zoom · drag to position · matches customer shop hero banner',
    mask: ImageCropMask.rectangle,
  );
}
