import { createCipheriv, createDecipheriv, randomBytes } from "node:crypto";

const IV_LENGTH = 12;

function decodeKey(keyBase64: string): Buffer {
  const key = Buffer.from(keyBase64, "base64");
  if (key.length !== 32) {
    throw new Error("INTEGRATION_CREDENTIALS_KEY must decode to 32 bytes");
  }
  return key;
}

export function encryptIntegrationSecret(
  plaintext: string,
  keyBase64: string,
  options?: { aad?: string },
): string {
  const key = decodeKey(keyBase64);
  const iv = randomBytes(IV_LENGTH);
  const cipher = createCipheriv("aes-256-gcm", key, iv);
  const aad = options?.aad?.trim();
  if (aad) {
    cipher.setAAD(Buffer.from(aad, "utf8"));
  }
  const encrypted = Buffer.concat([
    cipher.update(plaintext, "utf8"),
    cipher.final(),
  ]);
  const tag = cipher.getAuthTag();
  const ivB64 = iv.toString("base64");
  const cipherB64 = encrypted.toString("base64");
  const tagB64 = tag.toString("base64");
  if (aad) {
    return [
      "v2",
      Buffer.from(aad, "utf8").toString("base64"),
      ivB64,
      cipherB64,
      tagB64,
    ].join(":");
  }
  return ["v1", ivB64, cipherB64, tagB64].join(":");
}

export function decryptIntegrationSecret(
  blob: string,
  keyBase64: string,
  options?: { aad?: string },
): string {
  const parts = blob.split(":");
  let ivB64: string;
  let cipherB64: string;
  let tagB64: string;
  let expectedAad: string | undefined;

  if (parts[0] === "v2" && parts.length === 5) {
    expectedAad = Buffer.from(parts[1]!, "base64").toString("utf8");
    ivB64 = parts[2]!;
    cipherB64 = parts[3]!;
    tagB64 = parts[4]!;
  } else if (parts[0] === "v1" && parts.length === 4) {
    ivB64 = parts[1]!;
    cipherB64 = parts[2]!;
    tagB64 = parts[3]!;
  } else {
    throw new Error("Invalid integration secret ciphertext");
  }

  if (options?.aad && expectedAad && expectedAad !== options.aad) {
    throw new Error("Integration secret AAD mismatch");
  }

  const key = decodeKey(keyBase64);
  const iv = Buffer.from(ivB64, "base64");
  const ciphertext = Buffer.from(cipherB64, "base64");
  const tag = Buffer.from(tagB64, "base64");
  const decipher = createDecipheriv("aes-256-gcm", key, iv);
  const aad = options?.aad ?? expectedAad;
  if (aad) {
    decipher.setAAD(Buffer.from(aad, "utf8"));
  }
  decipher.setAuthTag(tag);
  return Buffer.concat([
    decipher.update(ciphertext),
    decipher.final(),
  ]).toString("utf8");
}
