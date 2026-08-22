/** Convert rupee decimal string/number to paise (minor units). */
export function toMinorUnits(amount: string | number): number {
  const value = typeof amount === "string" ? Number(amount) : amount;
  return Math.round(value * 100);
}

/** Convert paise to rupee decimal string for DB numeric columns. */
export function fromMinorUnits(minor: number): string {
  return (minor / 100).toFixed(2);
}

export function parseNumeric(value: string | null | undefined): number {
  if (!value) return 0;
  return Number(value);
}
