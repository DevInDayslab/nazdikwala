import crypto from "node:crypto";
import type { IntegrationConfig } from "../config/integration.config.js";
import {
  decryptWithIntegrationKey,
  encryptWithIntegrationKey,
} from "./integration-crypto.js";

export function generatePartnerSecret(): string {
  return crypto.randomBytes(32).toString("base64url");
}

export function encryptPartnerSecret(
  integration: IntegrationConfig,
  plaintext: string,
): string {
  return encryptWithIntegrationKey(integration.secretEncryptionKey, plaintext);
}

export function decryptPartnerSecret(
  integration: IntegrationConfig,
  ciphertext: string,
): string {
  return decryptWithIntegrationKey(integration.secretEncryptionKey, ciphertext);
}
