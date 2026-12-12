import sharp from "sharp";

/** Fixed sizes, so a client cannot make the server produce endless variants. */
const SIZES = [160, 320, 640, 1080, 1440];
const MAX_CACHE_BYTES = 32 * 1024 * 1024;
const cache = new Map<string, Buffer>();
let cacheBytes = 0;

export function imageSize(value: unknown): number | undefined {
  const wanted = Number(value);
  if (!Number.isFinite(wanted) || wanted <= 0) return undefined;
  return SIZES.find((size) => size >= wanted) ?? SIZES[SIZES.length - 1];
}

export const cachedVariant = (key: string) => cache.get(key);

/**
 * A WebP copy whose shorter side is at most [size]. Returns null when the
 * bytes cannot be decoded, so the caller sends the original.
 */
export async function makeVariant(key: string, bytes: Buffer, size: number) {
  try {
    const out = await sharp(bytes)
      .rotate()
      .resize({ width: size, height: size, fit: "outside", withoutEnlargement: true })
      // Visually clean at card size; smartSubsample keeps coloured edges crisp.
      .webp({ quality: 82, smartSubsample: true })
      .toBuffer();
    cache.set(key, out);
    cacheBytes += out.length;
    for (const [oldKey, old] of cache) {
      if (cacheBytes <= MAX_CACHE_BYTES) break;
      cache.delete(oldKey);
      cacheBytes -= old.length;
    }
    return out;
  } catch {
    return null;
  }
}
