import { createHash, createHmac } from "node:crypto";

import type { Env } from "../config/env.js";

export function objectStorageUrl(config: Env, storageKey: string) {
  const endpoint = config.objectStorage.endpoint.replace(/\/$/, "");
  const key = storageKey
    .split("/")
    .filter(Boolean)
    .map(encodeURIComponent)
    .join("/");
  return `${endpoint}/${config.objectStorage.bucket}/${key}`;
}

export function signS3Headers(input: {
  method: string;
  url: string;
  accessKey: string;
  secretKey: string;
  region: string;
  body: Buffer | Uint8Array | string;
  extraHeaders?: Record<string, string>;
  amzDate?: string;
}): Record<string, string> {
  const parsed = new URL(input.url);
  const amzDate = input.amzDate ?? formatAmzDate(new Date());
  const dateStamp = amzDate.slice(0, 8);
  const region = input.region.trim() || "auto";
  const payloadHash = sha256Hex(input.body);
  const headers: Record<string, string> = {
    host: parsed.host,
    "x-amz-content-sha256": payloadHash,
    "x-amz-date": amzDate,
  };
  for (const [key, value] of Object.entries(input.extraHeaders ?? {})) {
    headers[key.toLowerCase()] = value;
  }

  const signedHeaderNames = Object.keys(headers).sort();
  const canonicalHeaders = signedHeaderNames
    .map((name) => `${name}:${headers[name]!.trim()}\n`)
    .join("");
  const signedHeaders = signedHeaderNames.join(";");
  const canonicalRequest = [
    input.method.toUpperCase(),
    parsed.pathname || "/",
    parsed.searchParams.toString() ? parsed.search.slice(1) : "",
    canonicalHeaders,
    signedHeaders,
    payloadHash,
  ].join("\n");

  const credentialScope = `${dateStamp}/${region}/s3/aws4_request`;
  const stringToSign = [
    "AWS4-HMAC-SHA256",
    amzDate,
    credentialScope,
    sha256Hex(canonicalRequest),
  ].join("\n");
  const signature = hmac(
    signingKey(input.secretKey, dateStamp, region),
    stringToSign,
  ).toString("hex");

  headers.authorization = [
    `AWS4-HMAC-SHA256 Credential=${input.accessKey}/${credentialScope}`,
    `SignedHeaders=${signedHeaders}`,
    `Signature=${signature}`,
  ].join(", ");

  return headers;
}

export async function s3Fetch(
  config: Env,
  method: string,
  storageKey: string,
  body: Buffer | Uint8Array | string = "",
  extraHeaders?: Record<string, string>,
) {
  const url = objectStorageUrl(config, storageKey);
  const headers = signS3Headers({
    method,
    url,
    accessKey: config.objectStorage.accessKey,
    secretKey: config.objectStorage.secretKey,
    region: config.objectStorage.region,
    body,
    extraHeaders,
  });
  const requestBody =
    method === "GET" || method === "HEAD" ? undefined : toUint8Array(body);
  return fetch(url, {
    method,
    headers,
    body: requestBody as BodyInit | undefined,
  });
}

function formatAmzDate(date: Date) {
  return date
    .toISOString()
    .replace(/[-:]/g, "")
    .replace(/\.\d{3}Z$/, "Z");
}

function sha256Hex(data: Buffer | Uint8Array | string) {
  return createHash("sha256").update(data).digest("hex");
}

function hmac(key: Buffer | string, data: string) {
  return createHmac("sha256", key).update(data).digest();
}

function signingKey(secret: string, dateStamp: string, region: string) {
  const kDate = hmac(`AWS4${secret}`, dateStamp);
  const kRegion = hmac(kDate, region);
  const kService = hmac(kRegion, "s3");
  return hmac(kService, "aws4_request");
}

function toUint8Array(body: Buffer | Uint8Array | string): Uint8Array {
  if (typeof body === "string") {
    return new TextEncoder().encode(body);
  }
  if (body instanceof Uint8Array && !Buffer.isBuffer(body)) {
    return body;
  }
  return new Uint8Array(body);
}
