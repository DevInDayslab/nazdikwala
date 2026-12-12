export type CropViewport = { width: number; height: number };

export type CropTransform = {
  scale: number;
  offsetX: number;
  offsetY: number;
  rotationDeg: number;
};

export function coverFitSize(
  imageWidth: number,
  imageHeight: number,
  viewport: CropViewport,
): { width: number; height: number } {
  const imageAspect = imageWidth / imageHeight;
  const viewportAspect = viewport.width / viewport.height;
  if (imageAspect > viewportAspect) {
    const height = viewport.height;
    return { width: height * imageAspect, height };
  }
  const width = viewport.width;
  return { width, height: width / imageAspect };
}

function loadImageElement(src: string): Promise<HTMLImageElement> {
  return new Promise((resolve, reject) => {
    const image = new Image();
    image.onload = () => resolve(image);
    image.onerror = () => reject(new Error("Could not load image"));
    image.src = src;
  });
}

export function rotateImageToCanvas(
  image: HTMLImageElement,
  rotationDeg: number,
): HTMLCanvasElement {
  const normalized = ((rotationDeg % 360) + 360) % 360;
  const canvas = document.createElement("canvas");
  const ctx = canvas.getContext("2d");
  if (!ctx) throw new Error("Canvas unsupported");

  if (normalized === 0) {
    canvas.width = image.naturalWidth;
    canvas.height = image.naturalHeight;
    ctx.drawImage(image, 0, 0);
    return canvas;
  }

  const swap = normalized === 90 || normalized === 270;
  canvas.width = swap ? image.naturalHeight : image.naturalWidth;
  canvas.height = swap ? image.naturalWidth : image.naturalHeight;
  ctx.translate(canvas.width / 2, canvas.height / 2);
  ctx.rotate((normalized * Math.PI) / 180);
  ctx.drawImage(image, -image.naturalWidth / 2, -image.naturalHeight / 2);
  return canvas;
}

/** Ports vendor-app [ShopPhotoPickerService.cropToSpec] for the web canvas. */
export async function exportCroppedJpeg(
  imageSrc: string,
  viewport: CropViewport,
  transform: CropTransform,
  exportWidth: number,
  exportHeight: number,
): Promise<Blob> {
  const loaded = await loadImageElement(imageSrc);
  const rotated = rotateImageToCanvas(loaded, transform.rotationDeg);
  const working = rotated;
  const imageWidth = working.width;
  const imageHeight = working.height;

  const fitted = coverFitSize(imageWidth, imageHeight, viewport);
  const displayWidth = fitted.width * transform.scale;
  const displayHeight = fitted.height * transform.scale;
  const displayScale = displayWidth / imageWidth;
  const originX = viewport.width / 2 - displayWidth / 2 + transform.offsetX;
  const originY = viewport.height / 2 - displayHeight / 2 + transform.offsetY;

  const cropW = Math.min(
    Math.max(1, viewport.width / displayScale),
    imageWidth,
  );
  const cropH = Math.min(
    Math.max(1, viewport.height / displayScale),
    imageHeight,
  );

  const centerX = viewport.width / 2;
  const centerY = viewport.height / 2;
  const imageCenterX = (centerX - originX) / displayScale;
  const imageCenterY = (centerY - originY) / displayScale;

  const left = Math.min(
    Math.max(0, imageCenterX - cropW / 2),
    imageWidth - cropW,
  );
  const top = Math.min(
    Math.max(0, imageCenterY - cropH / 2),
    imageHeight - cropH,
  );

  const out = document.createElement("canvas");
  out.width = exportWidth;
  out.height = exportHeight;
  const ctx = out.getContext("2d");
  if (!ctx) throw new Error("Canvas unsupported");
  ctx.drawImage(
    working,
    left,
    top,
    cropW,
    cropH,
    0,
    0,
    exportWidth,
    exportHeight,
  );

  return new Promise((resolve, reject) => {
    out.toBlob(
      (blob) => (blob ? resolve(blob) : reject(new Error("Could not export image"))),
      "image/jpeg",
      0.92,
    );
  });
}
