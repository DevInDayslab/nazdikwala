/** Normalizes address text fields for duplicate detection (case/spacing). */
export function normalizeAddressPart(value: string | null | undefined): string {
  return (value ?? "").trim().toLowerCase().replace(/\s+/g, " ");
}

export type AddressIdentityFields = {
  addressLine: string;
  city: string;
  postalCode: string;
  landmark?: string | null;
};

export function addressIdentityKey(fields: AddressIdentityFields): string {
  const landmark = normalizeAddressPart(fields.landmark ?? "");
  return [
    normalizeAddressPart(fields.addressLine),
    normalizeAddressPart(fields.city),
    normalizeAddressPart(fields.postalCode),
    landmark,
  ].join("\0");
}

type WithMeta = AddressIdentityFields & {
  isDefault?: boolean | null;
  createdAt?: Date | string | null;
};

/** Keeps one row per physical address; prefers default, then oldest. */
export function pickCanonicalAddress<T extends WithMeta>(group: T[]): T {
  if (group.length === 1) return group[0]!;
  const sorted = [...group].sort((a, b) => {
    const aDefault = a.isDefault === true ? 1 : 0;
    const bDefault = b.isDefault === true ? 1 : 0;
    if (aDefault !== bDefault) return bDefault - aDefault;
    const aTime = a.createdAt ? new Date(a.createdAt).getTime() : 0;
    const bTime = b.createdAt ? new Date(b.createdAt).getTime() : 0;
    return aTime - bTime;
  });
  return sorted[0]!;
}

export function dedupeAddressRecords<T extends WithMeta>(rows: T[]): T[] {
  const groups = new Map<string, T[]>();
  for (const row of rows) {
    const key = addressIdentityKey(row);
    const list = groups.get(key) ?? [];
    list.push(row);
    groups.set(key, list);
  }
  return [...groups.values()].map(pickCanonicalAddress);
}

if (import.meta.main) {
  const keyA = addressIdentityKey({
    addressLine: "24B, Arera Colony",
    city: "Bhopal",
    postalCode: "462016",
  });
  const keyB = addressIdentityKey({
    addressLine: "  24b,   Arera Colony ",
    city: "BHOPAL",
    postalCode: "462016",
  });
  if (keyA !== keyB) {
    throw new Error("address dedupe normalization failed");
  }
}
