/* Reading Gloxal shop QR codes. Done in the page, so it works in every browser. */

/** The text inside a picture of a QR code, or null. */
export async function readQr(source: CanvasImageSource, width: number, height: number): Promise<string | null> {
  const { default: jsQR } = await import('jsqr');
  const scale = Math.min(1, 1000 / Math.max(width, height));
  const canvas = document.createElement('canvas');
  canvas.width = Math.round(width * scale);
  canvas.height = Math.round(height * scale);
  const context = canvas.getContext('2d', { willReadFrequently: true })!;
  context.drawImage(source, 0, 0, canvas.width, canvas.height);
  return jsQR(context.getImageData(0, 0, canvas.width, canvas.height).data, canvas.width, canvas.height)?.data ?? null;
}

export async function readQrFile(file: File) {
  const image = await createImageBitmap(file);
  return readQr(image, image.width, image.height);
}

/** The shop page behind a QR: a gloxal.com link or the shop ID itself. */
export function shopPath(value: string): string | null {
  const text = value.trim();
  const code = text.match(/(?:^|\/)((?:GX|NW)-[A-Za-z0-9-]+)\/?$/i)?.[1];
  if (code) return `/${code.toUpperCase()}/`;
  const id = text.match(/\/shops\/([A-Za-z0-9-]+)\/?$/)?.[1];
  return id ? `/shops/${id}/` : null;
}
