import crypto from "node:crypto";
import { describe, expect, test } from "bun:test";
import { computeIntegrationHmac } from "../src/integrations/integration-crypto.js";

const acceptance = process.env.REQUIRE_INTEGRATION_ACCEPTANCE === "1";
const bbBase = process.env.BILLING_BABA_E2E_URL?.replace(/\/$/, "");
const nwBase = process.env.NAZDIKWALA_E2E_URL?.replace(/\/$/, "");
const vendorJwt = process.env.NAZDIKWALA_E2E_VENDOR_JWT;

if (acceptance) {
  const missing: string[] = [];
  if (!process.env.DATABASE_URL) {
    missing.push("DATABASE_URL (NW)");
  }
  if (!bbBase) {
    missing.push("BILLING_BABA_E2E_URL");
  }
  if (!nwBase) {
    missing.push("NAZDIKWALA_E2E_URL");
  }
  if (!vendorJwt) {
    missing.push("NAZDIKWALA_E2E_VENDOR_JWT");
  }
  if (missing.length > 0) {
    throw new Error(
      `REQUIRE_INTEGRATION_ACCEPTANCE=1 but missing: ${missing.join(", ")}`,
    );
  }
}

describe.skipIf(!acceptance && !bbBase)("NW bilateral acceptance", () => {
  test("NW link/complete reaches BB when E2E env is configured", async () => {
    if (!acceptance || !bbBase || !nwBase || !vendorJwt) {
      return;
    }
    const ownerToken = process.env.BB_E2E_OWNER_TOKEN ?? "";
    const businessId = process.env.BB_E2E_BUSINESS_ID ?? "";
    if (!ownerToken || !businessId) {
      throw new Error("BB_E2E_OWNER_TOKEN and BB_E2E_BUSINESS_ID required");
    }

    const statusRes = await fetch(
      `${bbBase}/integrations/nazdikwala/status`,
      { headers: { authorization: `Bearer ${ownerToken}` } },
    );
    if (statusRes.status === 200) {
      const statusJson = (await statusRes.json()) as {
        data: { connected: boolean };
      };
      if (statusJson.data.connected) {
        await fetch(`${bbBase}/integrations/nazdikwala/disconnect`, {
          method: "POST",
          headers: {
            authorization: `Bearer ${ownerToken}`,
            "content-type": "application/json",
          },
          body: JSON.stringify({
            schema_version: 1,
            idempotency_key: crypto.randomUUID(),
          }),
        });
      }
    }

    const nwStatus = await fetch(
      `${nwBase}/vendors/me/integrations/billing-baba`,
      { headers: { authorization: `Bearer ${vendorJwt}` } },
    );
    if (nwStatus.status === 200) {
      const nwStatusJson = (await nwStatus.json()) as {
        data: { status: string };
      };
      if (nwStatusJson.data.status === "CONNECTED") {
        await fetch(`${nwBase}/vendors/me/integrations/billing-baba/disconnect`, {
          method: "POST",
          headers: {
            authorization: `Bearer ${vendorJwt}`,
            "content-type": "application/json",
          },
          body: JSON.stringify({
            schema_version: 1,
            idempotency_key: crypto.randomUUID(),
          }),
        });
      }
    }

    const initiated = await fetch(
      `${bbBase}/integrations/nazdikwala/link/initiate`,
      {
        method: "POST",
        headers: {
          "content-type": "application/json",
          authorization: `Bearer ${ownerToken}`,
        },
        body: JSON.stringify({
          schema_version: 1,
          business_id: businessId,
          idempotency_key: crypto.randomUUID(),
        }),
      },
    );
    expect(initiated.status).toBe(200);
    const initJson = (await initiated.json()) as {
      data: { link_challenge_id: string; challenge_code: string };
    };

    const completeRes = await fetch(
      `${nwBase}/vendors/me/integrations/billing-baba/link/complete`,
      {
        method: "POST",
        headers: {
          "content-type": "application/json",
          authorization: `Bearer ${vendorJwt}`,
        },
        body: JSON.stringify({
          schema_version: 1,
          link_challenge_id: initJson.data.link_challenge_id,
          challenge_code: initJson.data.challenge_code,
          idempotency_key: crypto.randomUUID(),
        }),
      },
    );
    expect(completeRes.status).toBe(200);
    const completeJson = (await completeRes.json()) as {
      data: { status: string; integration_id: string };
    };
    expect(completeJson.data.status).toBe("CONNECTED");
    expect(completeJson.data.integration_id).toBeTruthy();
  });
});
