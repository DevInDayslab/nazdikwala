/** Aligns with customer [MessagesFormatters] and vendor-app chat day pills. */
export const CHAT_TIME_ZONE = "Asia/Kolkata";

function calendarDayKey(instant: Date, timeZone: string): string {
  return new Intl.DateTimeFormat("en-CA", {
    timeZone,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(instant);
}

function shiftYmd(ymd: string, deltaDays: number): string {
  const [y, m, d] = ymd.split("-").map(Number);
  const shifted = new Date(Date.UTC(y, m - 1, d + deltaDays));
  return `${shifted.getUTCFullYear()}-${String(shifted.getUTCMonth() + 1).padStart(2, "0")}-${String(shifted.getUTCDate()).padStart(2, "0")}`;
}

export function parseChatTimestamp(raw: string | null | undefined): Date | null {
  const iso = raw?.trim();
  if (!iso) return null;
  const instant = new Date(iso);
  return Number.isNaN(instant.getTime()) ? null : instant;
}

export function dayDividerLabel(
  instant: Date,
  timeZone: string = CHAT_TIME_ZONE,
): string {
  const messageKey = calendarDayKey(instant, timeZone);
  const todayKey = calendarDayKey(new Date(), timeZone);
  if (messageKey === todayKey) return "Today";
  if (messageKey === shiftYmd(todayKey, -1)) return "Yesterday";

  return new Intl.DateTimeFormat("en-IN", {
    timeZone,
    day: "numeric",
    month: "long",
  }).format(instant);
}

export function shouldShowChatDayDivider(
  messages: ReadonlyArray<{ createdAt?: unknown }>,
  index: number,
  timeZone: string = CHAT_TIME_ZONE,
): boolean {
  const current = parseChatTimestamp(String(messages[index]?.createdAt ?? ""));
  if (!current) return index === 0;
  if (index === 0) return true;
  const previous = parseChatTimestamp(String(messages[index - 1]?.createdAt ?? ""));
  if (!previous) return true;
  return calendarDayKey(current, timeZone) !== calendarDayKey(previous, timeZone);
}
