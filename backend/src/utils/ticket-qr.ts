import { createHmac, timingSafeEqual } from "node:crypto";

const PREFIX = "nw1";

export function newTicketCode() {
  return `NW${crypto.randomUUID().replace(/-/g, "").slice(0, 10).toUpperCase()}`;
}

export function buildTicketQrPayload(
  secret: string,
  ticketId: string,
  ticketCode: string,
) {
  const body = `${ticketId}.${ticketCode}`;
  const sig = createHmac("sha256", secret).update(body).digest("hex").slice(0, 16);
  return `${PREFIX}.${ticketId}.${ticketCode}.${sig}`;
}

export function parseTicketQrPayload(secret: string, payload: string) {
  const parts = payload.trim().split(".");
  if (parts.length !== 4 || parts[0] !== PREFIX) {
    return null;
  }
  const [, ticketId, ticketCode, sig] = parts;
  if (!ticketId || !ticketCode || !sig) {
    return null;
  }
  const expected = createHmac("sha256", secret)
    .update(`${ticketId}.${ticketCode}`)
    .digest("hex")
    .slice(0, 16);
  const a = Buffer.from(sig, "utf8");
  const b = Buffer.from(expected, "utf8");
  if (a.length !== b.length || !timingSafeEqual(a, b)) {
    return null;
  }
  return { ticketId, ticketCode };
}
