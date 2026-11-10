import { describe, expect, test } from "bun:test";

import { normalizeApiBaseUrl } from "../src/lib/api-base";
import {
  allowsBackendOtp,
  paymentConfirmPayload,
  vendorHomeDestination,
} from "../src/lib/vendor-home";

describe("vendor home gate", () => {
  test("sends users without a shop to onboarding", () => {
    expect(vendorHomeDestination(null)).toBe("/onboarding");
  });

  test("sends unverified shops to pending", () => {
    expect(
      vendorHomeDestination({
        id: "v1",
        name: "Test shop",
        isVerified: false,
        verificationStatus: "PENDING",
      }),
    ).toBe("/pending");
  });

  test("sends verified shops to the dashboard", () => {
    expect(
      vendorHomeDestination({
        id: "v1",
        name: "Test shop",
        isVerified: true,
        verificationStatus: "VERIFIED",
      }),
    ).toBe("/");
  });
});

describe("API base URL", () => {
  test("appends /v1 when missing", () => {
    expect(normalizeApiBaseUrl("http://localhost:8080")).toBe(
      "http://localhost:8080/v1",
    );
  });

  test("keeps existing /v1 suffix", () => {
    expect(normalizeApiBaseUrl("http://localhost:8080/v1/")).toBe(
      "http://localhost:8080/v1",
    );
  });
});

describe("OTP mode", () => {
  test("uses backend OTP on local APIs when MSG91 is not configured", () => {
    expect(
      allowsBackendOtp({
        apiBaseUrl: "http://localhost:8080/v1",
        msg91Configured: false,
        useDevOtp: false,
      }),
    ).toBe(true);
  });

  test("uses backend OTP when USE_DEV_OTP is set", () => {
    expect(
      allowsBackendOtp({
        apiBaseUrl: "https://api.nazdikwala.app/v1",
        msg91Configured: true,
        useDevOtp: true,
      }),
    ).toBe(true);
  });

  test("does not use backend OTP on production when MSG91 is configured", () => {
    expect(
      allowsBackendOtp({
        apiBaseUrl: "https://api.nazdikwala.app/v1",
        msg91Configured: true,
        useDevOtp: false,
      }),
    ).toBe(false);
  });
});

describe("payment confirm payload", () => {
  test("marks received payments", () => {
    expect(paymentConfirmPayload({ vendorId: "v1", received: true })).toEqual({
      role: "vendor",
      vendorId: "v1",
      outcome: "received",
    });
  });

  test("marks denied payments with an optional reason", () => {
    expect(
      paymentConfirmPayload({
        vendorId: "v1",
        received: false,
        reason: "No credit",
      }),
    ).toEqual({
      role: "vendor",
      vendorId: "v1",
      outcome: "denied",
      reason: "No credit",
    });
  });
});
