import type { AuthUser, VendorProfile } from "./types";
import { tenDigitPhone, vendorDisplayInitials } from "./vendor-home";

export function formatUserPhone(phone: string | undefined | null): string {
  const digits = tenDigitPhone(phone ?? "");
  if (digits.length !== 10) return (phone ?? "").trim();
  return `+91 ${digits.slice(0, 5)} ${digits.slice(5)}`;
}

/** Account label for sidebar footer — prefer signed-in user, not shop branding. */
export function sidebarAccountTitle(
  user: AuthUser | null | undefined,
  vendor: VendorProfile | null | undefined,
): string {
  const userName = user?.name?.trim();
  if (userName) return userName;
  const phone = user?.phone?.trim();
  if (phone) return formatUserPhone(phone);
  return vendor?.name?.trim() || "Vendor account";
}

export function sidebarAccountSubtitle(
  user: AuthUser | null | undefined,
  vendor: VendorProfile | null | undefined,
): string {
  void user;
  void vendor;
  return "Vendor account";
}

export function userDisplayInitials(
  user: AuthUser | null | undefined,
  vendor: VendorProfile | null | undefined,
): string {
  const title = sidebarAccountTitle(user, vendor);
  if (title === "Vendor account") return "VA";
  return vendorDisplayInitials(title);
}
