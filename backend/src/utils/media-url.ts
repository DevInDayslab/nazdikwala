/** Turns private object-storage URLs into API-relative media paths. */

const STORAGE_FILE_RE =
  /\/(?:vendor_banner|profile_image|product_image|generic|visual_search|payment_screenshot)\/([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})\.[a-z0-9]+$/i;

export function toPublicMediaUrl(url: string | null | undefined): string | null {
  if (url == null) return null;
  const trimmed = url.trim();
  if (!trimmed) return null;
  if (trimmed.startsWith("/v1/media/")) return trimmed;

  try {
    const parsed = new URL(trimmed);
    const match = STORAGE_FILE_RE.exec(parsed.pathname);
    if (match) {
      return `/v1/media/${match[1]}/content`;
    }
  } catch {
    // Relative paths that aren't media routes stay as-is.
  }

  return trimmed;
}
