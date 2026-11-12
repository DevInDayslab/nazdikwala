import { describe, expect, it } from "bun:test";

import {
  isOpenAtTime,
  isVendorOpenForCustomers,
  isVendorOpenForCustomersNow,
  isVendorOpenNow,
  isWithinVendorScheduledHours,
  parseTimeToMinutes,
} from "../src/utils/operating-hours.js";

describe("operating-hours", () => {
  it("parses 24-hour and 12-hour times", () => {
    expect(parseTimeToMinutes("18:00")).toBe(18 * 60);
    expect(parseTimeToMinutes("2:00 AM")).toBe(2 * 60);
    expect(parseTimeToMinutes("10:30 PM")).toBe(22 * 60 + 30);
  });

  it("handles same-day hours", () => {
    const hours = [{ dayOfWeek: 1, opensAt: "09:00", closesAt: "21:00" }];
    expect(isOpenAtTime(hours, 1, 10 * 60)).toBe(true);
    expect(isOpenAtTime(hours, 1, 22 * 60)).toBe(false);
  });

  it("handles overnight hours crossing midnight", () => {
    const hours = [{ dayOfWeek: 5, opensAt: "18:00", closesAt: "02:00" }];
    expect(isOpenAtTime(hours, 5, 20 * 60)).toBe(true);
    expect(isOpenAtTime(hours, 5, 1 * 60)).toBe(true);
    expect(isOpenAtTime(hours, 5, 10 * 60)).toBe(false);
    expect(isOpenAtTime(hours, 6, 1 * 60)).toBe(true);
    expect(isOpenAtTime(hours, 6, 3 * 60)).toBe(false);
  });

  it("falls back to vendor open/close strings", () => {
    const open = isVendorOpenNow(
      [],
      { openTime: "6:00 PM", closeTime: "2:00 AM" },
      new Date("2026-08-20T20:30:00+05:30"),
    );
    expect(open).toBe(true);
  });

  it("lets Closed override weekly hours for customers", () => {
    expect(isVendorOpenForCustomers("OPEN")).toBe(true);
    expect(isVendorOpenForCustomers("BUSY")).toBe(true);
    expect(isVendorOpenForCustomers("CLOSED")).toBe(false);
  });

  it("keeps a Closed shop closed even during weekly hours", () => {
    const hours = [{ dayOfWeek: 5, opensAt: "09:00", closesAt: "22:30" }];
    const fridayEvening = new Date("2026-09-18T18:38:00+05:30");
    expect(
      isVendorOpenForCustomersNow("CLOSED", hours, undefined, fridayEvening),
    ).toBe(false);
    expect(
      isVendorOpenForCustomersNow("OPEN", hours, undefined, fridayEvening),
    ).toBe(true);
  });

  it("reports Open now outside weekly hours when manually Open", () => {
    const hours = [{ dayOfWeek: 5, opensAt: "09:00", closesAt: "22:30" }];
    const fridayNight = new Date("2026-09-18T23:10:00+05:30");
    expect(
      isVendorOpenForCustomersNow("OPEN", hours, undefined, fridayNight),
    ).toBe(true);
    expect(isWithinVendorScheduledHours(hours, undefined, fridayNight)).toBe(
      false,
    );
  });
});
