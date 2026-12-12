import { describe, expect, it } from "bun:test";

import {
  formatUserPhone,
  sidebarAccountSubtitle,
  sidebarAccountTitle,
} from "@/lib/user-display";

describe("sidebar account labels", () => {
  it("prefers user name over shop name", () => {
    expect(
      sidebarAccountTitle(
        { id: "1", phone: "+919876543210", name: "Rahul", email: null, profileImageUrl: null, role: "VENDOR" },
        { id: "v1", name: "Saksham Store" },
      ),
    ).toBe("Rahul");
  });

  it("falls back to formatted phone then shop name", () => {
    expect(
      sidebarAccountTitle(
        { id: "1", phone: "+919876543210", name: null, email: null, profileImageUrl: null, role: "VENDOR" },
        { id: "v1", name: "Saksham Store" },
      ),
    ).toBe("+91 98765 43210");
    expect(sidebarAccountTitle(null, { id: "v1", name: "Saksham Store" })).toBe(
      "Saksham Store",
    );
  });

  it("uses vendor account subtitle when only phone is shown as title", () => {
    expect(
      sidebarAccountSubtitle(
        { id: "1", phone: "+919876543210", name: null, email: null, profileImageUrl: null, role: "VENDOR" },
        { id: "v1", name: "Saksham Store", nazdikwalaId: "NW-VN-1" },
      ),
    ).toBe("Vendor account");
  });

  it("formats ten-digit phone", () => {
    expect(formatUserPhone("+919876543210")).toBe("+91 98765 43210");
  });
});
