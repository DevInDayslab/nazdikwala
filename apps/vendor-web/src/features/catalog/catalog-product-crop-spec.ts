import type { ImageCropDialogSpec } from "@/components/vendor/image-crop-dialog";

/** Matches Flutter `ImageCropSpec.catalogProduct` / customer catalogue tiles (1:1 @ 1024). */
export const CATALOG_PRODUCT_CROP: ImageCropDialogSpec = {
  aspectRatio: 1,
  exportWidthPx: 1024,
  exportHeightPx: 1024,
  title: "Edit product photo",
  hint: "Drag to position · scroll or slider to zoom · matches customer catalogue tile (1:1)",
  mask: "rounded",
};
