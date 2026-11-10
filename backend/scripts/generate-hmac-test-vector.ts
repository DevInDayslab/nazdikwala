#!/usr/bin/env bun
/** One-off: regenerate tests/fixtures/hmac-test-vector.json. ASSUMPTION: not confirmed by Ishu. */
import { writeFileSync } from "node:fs";
import { resolve } from "node:path";

import { computeIntegrationHmac } from "../src/utils/partner-hmac.js";

const secret = "test-partner-secret-for-vectors-only";
const timestamp = "1700000000";
const rawBody = '{"schema_version":1,"event_id":"ev-1"}';
const expectedSignatureHex = computeIntegrationHmac(secret, timestamp, rawBody);

const out = {
  description:
    "Fixed vectors for BB-aligned HMAC (ASSUMPTION: not confirmed by Ishu)",
  vectors: [{ secret, timestamp, rawBody, expectedSignatureHex }],
};

const target = resolve(
  import.meta.dirname,
  "../tests/fixtures/hmac-test-vector.json",
);
writeFileSync(target, `${JSON.stringify(out, null, 2)}\n`, "utf8");
console.log(`Wrote ${target}`);
