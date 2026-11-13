import { asNumber, asString } from "@/components/vendor/ui";

export function sortCatalogSections(rows: Array<Record<string, unknown>>) {
  return [...rows].sort((left, right) => {
    const order = asNumber(left.sortOrder, 0) - asNumber(right.sortOrder, 0);
    if (order !== 0) return order;
    return asString(left.name).localeCompare(asString(right.name));
  });
}
