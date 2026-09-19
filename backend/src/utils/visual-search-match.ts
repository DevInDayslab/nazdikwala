export type VisualSearchHit = {
  productId: string;
  vendorId: string;
  name: string;
  imageUrl?: string | null;
  isSponsored: boolean;
  exact: boolean;
  distanceMeters: number;
};

export function normalizeProductText(value: string): string {
  return value.toLowerCase().replace(/[^a-z0-9]+/g, " ").trim();
}

export function productMatchKind(
  name: string,
  subtitle: string | null | undefined,
  query: string,
  labels: string[],
): "exact" | "related" | null {
  const hay = normalizeProductText(`${name} ${subtitle ?? ""}`);
  const q = normalizeProductText(query);
  if (q.length >= 3 && (hay === q || hay.includes(q))) {
    return "exact";
  }
  for (const label of labels) {
    const needle = normalizeProductText(label);
    if (needle.length >= 3 && hay.includes(needle)) {
      return "related";
    }
  }
  return null;
}

export function rankVisualSearchHits<T extends VisualSearchHit>(
  hits: T[],
  limit = 12,
): T[] {
  return [...hits]
    .sort((a, b) => {
      if (a.isSponsored !== b.isSponsored) return a.isSponsored ? -1 : 1;
      if (a.exact !== b.exact) return a.exact ? -1 : 1;
      return a.distanceMeters - b.distanceMeters;
    })
    .slice(0, limit);
}
