import { describe, expect, it } from "bun:test";

import {
  buildTicketQrPayload,
  parseTicketQrPayload,
  newTicketCode,
} from "../src/utils/ticket-qr.js";

describe("ticket QR payload", () => {
  it("round-trips a signed payload and rejects tampering", () => {
    const secret = "test-secret";
    const id = "11111111-1111-1111-1111-111111111111";
    const code = newTicketCode();
    const payload = buildTicketQrPayload(secret, id, code);
    expect(parseTicketQrPayload(secret, payload)).toEqual({
      ticketId: id,
      ticketCode: code,
    });
    expect(parseTicketQrPayload(secret, payload.replace(code, "NWFFFFFFFFFF"))).toBeNull();
    expect(parseTicketQrPayload("other", payload)).toBeNull();
  });
});
