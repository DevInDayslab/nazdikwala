import { describe, expect, test } from "bun:test";
import { shouldNwDisconnectForBillingBabaLinkState } from "../src/integrations/integration-peer-reconcile";

describe("shouldNwDisconnectForBillingBabaLinkState", () => {
  test("skips pending peer", () => {
    expect(
      shouldNwDisconnectForBillingBabaLinkState({
        connected: false,
        status: "PENDING",
      }),
    ).toBe(false);
  });

  test("disconnects on explicit BB disconnected", () => {
    expect(
      shouldNwDisconnectForBillingBabaLinkState({
        connected: false,
        status: "DISCONNECTED",
      }),
    ).toBe(true);
  });
});
