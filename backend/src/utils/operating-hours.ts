export type OperatingHoursEntry = {
  dayOfWeek: number;
  opensAt: string;
  closesAt: string;
  isClosed?: boolean;
};

/** Manual CLOSED hides the shop; OPEN and BUSY are live regardless of schedule. */
export function isVendorOpenForCustomers(operationalStatus: string): boolean {
  return operationalStatus === "OPEN" || operationalStatus === "BUSY";
}

/** Customer-facing "open now" follows manual status, not the weekly timetable. */
export function isVendorOpenForCustomersNow(
  operationalStatus: string,
  _hours: OperatingHoursEntry[] = [],
  _fallback?: { openTime?: string | null; closeTime?: string | null },
  _now?: Date,
): boolean {
  return isVendorOpenForCustomers(operationalStatus);
}

/** Whether the current moment falls inside configured weekly hours (vendor warning UX). */
export function isWithinVendorScheduledHours(
  hours: OperatingHoursEntry[] = [],
  fallback?: { openTime?: string | null; closeTime?: string | null },
  now?: Date,
): boolean {
  return isVendorOpenNow(hours, fallback, now);
}

const TIME_24H_PATTERN = /^([01]?\d|2[0-3]):([0-5]\d)$/;

export function parseTimeToMinutes(time: string): number | null {
  const normalized = time.trim();
  const match24 = normalized.match(TIME_24H_PATTERN);
  if (match24) {
    return Number(match24[1]) * 60 + Number(match24[2]);
  }

  const match12 = normalized.match(/^(\d{1,2}):(\d{2})\s*(AM|PM)$/i);
  if (!match12) {
    return null;
  }

  let hours = Number(match12[1]) % 12;
  const minutes = Number(match12[2]);
  if (match12[3].toUpperCase() === "PM") {
    hours += 12;
  }
  return hours * 60 + minutes;
}

export function formatMinutesTo12Hour(minutes: number): string {
  const normalized = ((minutes % (24 * 60)) + 24 * 60) % (24 * 60);
  const hours24 = Math.floor(normalized / 60);
  const mins = normalized % 60;
  const period = hours24 >= 12 ? "PM" : "AM";
  const hours12 = hours24 % 12 || 12;
  return `${hours12}:${mins.toString().padStart(2, "0")} ${period}`;
}

function isWithinSlot(
  currentMinutes: number,
  opensMinutes: number,
  closesMinutes: number,
): boolean {
  if (closesMinutes > opensMinutes) {
    return currentMinutes >= opensMinutes && currentMinutes < closesMinutes;
  }

  if (closesMinutes < opensMinutes) {
    return currentMinutes >= opensMinutes || currentMinutes < closesMinutes;
  }

  return false;
}

export function isOpenAtTime(
  hours: OperatingHoursEntry[],
  dayOfWeek: number,
  currentMinutes: number,
): boolean {
  const today = hours.find((entry) => entry.dayOfWeek === dayOfWeek);
  if (today && !today.isClosed) {
    const opens = parseTimeToMinutes(today.opensAt);
    const closes = parseTimeToMinutes(today.closesAt);
    if (opens != null && closes != null) {
      if (isWithinSlot(currentMinutes, opens, closes)) {
        return true;
      }
    }
  }

  const yesterday = (dayOfWeek + 6) % 7;
  const previousDay = hours.find((entry) => entry.dayOfWeek === yesterday);
  if (!previousDay || previousDay.isClosed) {
    return false;
  }

  const opens = parseTimeToMinutes(previousDay.opensAt);
  const closes = parseTimeToMinutes(previousDay.closesAt);
  if (opens == null || closes == null || closes >= opens) {
    return false;
  }

  return currentMinutes < closes;
}

export function isVendorOpenNow(
  hours: OperatingHoursEntry[],
  fallback?: { openTime?: string | null; closeTime?: string | null },
  now: Date = new Date(),
  timeZone = "Asia/Kolkata",
): boolean {
  const parts = new Intl.DateTimeFormat("en-US", {
    timeZone,
    weekday: "short",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  }).formatToParts(now);

  const weekday = parts.find((part) => part.type === "weekday")?.value ?? "";
  const hour = Number(parts.find((part) => part.type === "hour")?.value ?? "0");
  const minute = Number(
    parts.find((part) => part.type === "minute")?.value ?? "0",
  );

  const dayMap: Record<string, number> = {
    Sun: 0,
    Mon: 1,
    Tue: 2,
    Wed: 3,
    Thu: 4,
    Fri: 5,
    Sat: 6,
  };
  const dayOfWeek = dayMap[weekday] ?? now.getDay();
  const currentMinutes = hour * 60 + minute;

  if (hours.length > 0) {
    return isOpenAtTime(hours, dayOfWeek, currentMinutes);
  }

  if (!fallback?.openTime || !fallback.closeTime) {
    return false;
  }

  const opens = parseTimeToMinutes(fallback.openTime);
  const closes = parseTimeToMinutes(fallback.closeTime);
  if (opens == null || closes == null) {
    return false;
  }

  return isWithinSlot(currentMinutes, opens, closes);
}
