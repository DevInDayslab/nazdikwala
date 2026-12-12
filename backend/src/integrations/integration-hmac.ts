/** Canonical HMAC lives in `utils/partner-hmac.ts`; re-export for integration-layer imports. */
export {
  INTEGRATION_HMAC_TIMESTAMP_SKEW_SECONDS,
  INTEGRATION_HEADER_TIMESTAMP,
  INTEGRATION_HEADER_SIGNATURE,
  INTEGRATION_HEADER_INTEGRATION_ID,
  INTEGRATION_HEADER_NONCE,
  buildIntegrationHmacPayload,
  computeIntegrationHmac,
  computeHmac,
  verifyIntegrationHmac,
  verifyHmac,
  type IntegrationHmacVerifyResult,
} from "../utils/partner-hmac.js";
