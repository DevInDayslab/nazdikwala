import type { ImageCropDialogSpec } from "@/components/vendor/image-crop-dialog";

/** Matches Flutter shop panel / customer category tiles (1:1 @ 512). */
export const CATALOG_SECTION_CROP: ImageCropDialogSpec = {
  aspectRatio: 1,
  exportWidthPx: 512,
  exportHeightPx: 512,
  title: "Edit section photo",
  hint: "Drag to position · scroll or slider to zoom · matches customer catalogue categories (1:1)",
  mask: "circle",
};
