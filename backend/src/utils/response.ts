export interface ApiListMeta {
  nextCursor?: string | null;
}

export interface ApiListResponse<T> {
  data: T[];
  nextCursor?: string | null;
}

export function listResponse<T>(
  items: T[],
  nextCursor?: string | null,
): ApiListResponse<T> {
  return {
    data: items,
    nextCursor: nextCursor ?? null,
  };
}
