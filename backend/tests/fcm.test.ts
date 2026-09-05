import { describe, expect, it } from "bun:test";

import { FcmService } from "../src/services/fcm.service.js";
import type { Env } from "../src/config/env.js";

const env = {
  fcm: { projectId: "", clientEmail: "", privateKey: "" },
} as Env;

describe("FcmService", () => {
  it("does not send to local install tokens", async () => {
    const fcm = new FcmService(env);
    const result = await fcm.sendToTokens({
      tokens: ["local-install-token-abc123"],
      title: "Hi",
      body: "There",
    });
    expect(result.sent).toBe(0);
    expect(result.failed).toBe(1);
  });
});
