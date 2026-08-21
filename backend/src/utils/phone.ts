const TEN_DIGIT_PHONE_REGEX = /^\d{10}$/;

export function normalizeTenDigitPhone(raw: string): string | null {
  const digits = raw.replace(/\D/g, "");
  if (digits.length === 10) return digits;
  if (digits.length === 12 && digits.startsWith("91")) return digits.slice(2);
  if (digits.length === 11 && digits.startsWith("0")) return digits.slice(1);
  return null;
}

export function toStoredPhone(raw: string): string {
  const tenDigit = normalizeTenDigitPhone(raw);
  if (!tenDigit || !TEN_DIGIT_PHONE_REGEX.test(tenDigit)) {
    throw new Error("Invalid phone number");
  }
  return `+91${tenDigit}`;
}

export function toMsg91Mobile(raw: string): string {
  const tenDigit = normalizeTenDigitPhone(raw);
  if (!tenDigit || !TEN_DIGIT_PHONE_REGEX.test(tenDigit)) {
    throw new Error("Invalid phone number");
  }
  return `91${tenDigit}`;
}
