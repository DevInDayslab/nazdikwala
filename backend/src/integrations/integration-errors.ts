import { unauthorized } from "../utils/errors.js";

export function integrationNotConfigured() {
  return unauthorized("Integration is not configured");
}

export function integrationSignatureInvalid() {
  return unauthorized("INTEGRATION_SIGNATURE_INVALID");
}

export function integrationTimestampSkew() {
  return unauthorized("INTEGRATION_TIMESTAMP_SKEW");
}
