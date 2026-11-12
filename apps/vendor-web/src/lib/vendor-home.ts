import type { VendorHomeDestination, VendorProfile } from "./types";

export function vendorDisplayInitials(name: string | undefined | null): string {
  const trimmed = (name ?? "").trim();
  if (!trimmed) return "VS";
  const parts = trimmed.split(/\s+/).filter(Boolean);
  if (parts.length === 1) {
    return parts[0].slice(0, 2).toUpperCase();
  }
  return `${parts[0][0] ?? ""}${parts[1][0] ?? ""}`.toUpperCase();
}

export function isLocalDevApiUrl(url: string) {
  const host = (() => {
    try {
      return new URL(url).hostname.toLowerCase();
    } catch {
      return "";
    }
  })();
  if (
    host === "localhost" ||
    host === "127.0.0.1" ||
    host === "10.0.2.2"
  ) {
    return true;
  }
  const parts = host.split(".");
  if (parts.length !== 4) return false;
  const nums = parts.map((part) => Number(part));
  if (nums.some((n) => !Number.isInteger(n) || n < 0 || n > 255)) return false;
  const [a, b] = nums;
  if (a === 10) return true;
  if (a === 192 && b === 168) return true;
  if (a === 172 && b >= 16 && b <= 31) return true;
  return false;
}

export function allowsBackendOtp({
  apiBaseUrl,
  msg91Configured,
  useDevOtp,
}: {
  apiBaseUrl: string;
  msg91Configured: boolean;
  useDevOtp: boolean;
}) {
  if (useDevOtp) return true;
  if (msg91Configured) return false;
  return isLocalDevApiUrl(apiBaseUrl);
}

export function isVendorVerified(vendor: VendorProfile | null | undefined) {
  if (!vendor) return false;
  return Boolean(
    vendor.isVerified || vendor.verificationStatus === "VERIFIED",
  );
}

export function vendorHomeDestination(
  vendor: VendorProfile | null | undefined,
): VendorHomeDestination {
  if (!vendor) return "/onboarding";
  if (!isVendorVerified(vendor)) return "/pending";
  return "/";
}

export function paymentConfirmPayload({
  vendorId,
  received,
  reason,
}: {
  vendorId: string;
  received: boolean;
  reason?: string;
}) {
  return {
    role: "vendor" as const,
    vendorId,
    outcome: received ? ("received" as const) : ("denied" as const),
    ...(received || !reason ? {} : { reason }),
  };
}

export function shopQrPayload(shopId: string) {
  return `https://nazdikwala.app/home/shops/${shopId}`;
}

export function tenDigitPhone(phone: string) {
  const digits = phone.replace(/\D/g, "");
  if (digits.length === 12 && digits.startsWith("91")) return digits.slice(2);
  return digits;
}

export const OTHER_BUSINESS_CATEGORY = {
  id: "other",
  label: "Other",
  vendorKind: "SHOP" as const,
};

export function resolveShopOperationalStatus(
  vendor: VendorProfile | null,
): "OPEN" | "BUSY" | "CLOSED" {
  const raw = vendor?.operationalStatus?.trim();
  if (raw === "OPEN" || raw === "BUSY" || raw === "CLOSED") {
    return raw;
  }
  if (vendor?.isOpen === false) return "CLOSED";
  return "OPEN";
}

const TIME_24H = /^([01]?\d|2[0-3]):([0-5]\d)$/;

function parseTimeToMinutes(time: string): number | null {
  const match = time.trim().match(TIME_24H);
  if (!match) return null;
  return Number(match[1]) * 60 + Number(match[2]);
}

/** Mirrors backend schedule check — for outside-hours warnings only. */
export function isWithinVendorScheduledHours(
  hours: VendorProfile["operatingHours"],
  now = new Date(),
): boolean {
  const dayOfWeek = now.getDay();
  const currentMinutes = now.getHours() * 60 + now.getMinutes();
  const today = hours?.find((row) => row.dayOfWeek === dayOfWeek);
  if (today && !today.isClosed) {
    const opens = parseTimeToMinutes(today.opensAt);
    const closes = parseTimeToMinutes(today.closesAt);
    if (opens != null && closes != null) {
      if (closes > opens) {
        if (currentMinutes >= opens && currentMinutes < closes) return true;
      } else if (closes < opens) {
        if (currentMinutes >= opens || currentMinutes < closes) return true;
      }
    }
  }
  const yesterday = (dayOfWeek + 6) % 7;
  const previous = hours?.find((row) => row.dayOfWeek === yesterday);
  if (!previous?.isClosed) {
    const opens = parseTimeToMinutes(previous?.opensAt ?? "");
    const closes = parseTimeToMinutes(previous?.closesAt ?? "");
    if (opens != null && closes != null && closes < opens) {
      if (currentMinutes < closes) return true;
    }
  }
  return false;
}
