import { cachedVariant, makeVariant } from "../http/image-variant.js";
import { mkdir, unlink, writeFile } from "node:fs/promises";
import path from "node:path";
import { randomUUID } from "node:crypto";

import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import {
  badRequest,
  conflict,
  forbidden,
  notFound,
  unprocessable,
} from "../utils/errors.js";
import { enhanceGroceryProductImage } from "../utils/gemini-image.js";
import { mediaAssetIdFromUrl, toPublicMediaUrl } from "../utils/media-url.js";
import { s3Fetch } from "../utils/s3.js";

const ALLOWED_MIME = new Set([
  "image/jpeg",
  "image/png",
  "image/webp",
  "image/heic",
  "image/heif",
  "video/mp4",
  "video/quicktime",
]);

const MAX_BYTES = 8 * 1024 * 1024;
/** A short story clip, compressed on the phone first. */
const MAX_VIDEO_BYTES = 30 * 1024 * 1024;
const maxBytesFor = (mime: string) =>
  mime.startsWith("video/") ? MAX_VIDEO_BYTES : MAX_BYTES;

function objectStorageConfigured(config: Env) {
  return Boolean(
    config.objectStorage.endpoint &&
      config.objectStorage.bucket &&
      config.objectStorage.accessKey &&
      config.objectStorage.secretKey,
  );
}

async function putObject(
  config: Env,
  storageKey: string,
  body: Buffer,
  contentType: string,
) {
  const response = await s3Fetch(config, "PUT", storageKey, body, {
    "content-type": contentType,
  });
  if (!response.ok) {
    throw badRequest(`Object storage upload failed (${response.status})`);
  }
}

async function getObject(config: Env, storageKey: string) {
  const response = await s3Fetch(config, "GET", storageKey);
  if (!response.ok) {
    throw notFound("Media content not found");
  }
  return Buffer.from(await response.arrayBuffer());
}

export class MediaService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  async createUploadIntent(
    userId: string,
    input: {
      purpose:
        | "payment_screenshot"
        | "product_image"
        | "profile_image"
        | "vendor_banner"
        | "visual_search"
        | "upi_qr"
        | "listing_image"
        | "story_video"
        | "generic";
      contentType: string;
      byteSize?: number;
    },
  ) {
    if (!ALLOWED_MIME.has(input.contentType)) {
      throw badRequest("Unsupported media content type");
    }
    if (
      input.byteSize != null &&
      input.byteSize > maxBytesFor(input.contentType)
    ) {
      throw badRequest("File is too large");
    }

    const assetId = randomUUID();
    const storageKey = [
      this.config.apiEnv,
      "users",
      userId,
      input.purpose,
      `${assetId}${extensionFor(input.contentType)}`,
    ].join("/");

    const asset = await this.repos.media.create({
      storageKey,
      mimeType: input.contentType,
      fileSize: input.byteSize,
      ownerType: "user",
      ownerId: userId,
      purpose: input.purpose,
    });

    const expiresAt = new Date(Date.now() + 15 * 60 * 1000);

    return {
      assetId: asset.id,
      uploadUrl: `/v1/media/${asset.id}/content`,
      method: "PUT" as const,
      headers: {
        "Content-Type": input.contentType,
      },
      expiresAt: expiresAt.toISOString(),
      maxBytes: MAX_BYTES,
    };
  }

  async uploadContent(
    userId: string,
    assetId: string,
    body: Buffer,
    contentType?: string,
  ) {
    const asset = await this.repos.media.findOwnedByUser(assetId, userId);
    if (!asset) throw notFound("Media asset not found");
    if (asset.status === "UPLOADED") {
      return this.serialize(asset);
    }
    if (body.byteLength === 0) {
      throw badRequest("Empty upload body");
    }
    if (body.byteLength > maxBytesFor(asset.mimeType)) {
      throw badRequest("File is too large");
    }
    if (contentType && contentType !== asset.mimeType) {
      throw badRequest("Content-Type does not match upload intent");
    }

    const uploadsRoot = path.join(process.cwd(), ".media-uploads");
    const writeLocal = async () => {
      await mkdir(path.dirname(path.join(uploadsRoot, asset.storageKey)), {
        recursive: true,
      });
      await writeFile(path.join(uploadsRoot, asset.storageKey), body);
    };

    let usedObjectStorage = objectStorageConfigured(this.config);
    if (usedObjectStorage) {
      try {
        await putObject(
          this.config,
          asset.storageKey,
          body,
          contentType ?? asset.mimeType,
        );
      } catch (error) {
        // ponytail: local disk if signed S3 PUT is rejected outside production.
        // Upgrade: drop this branch once bucket credentials are always valid.
        if (this.config.apiEnv === "production") throw error;
        usedObjectStorage = false;
      }
    }
    if (!usedObjectStorage) {
      await writeLocal();
    }

    // Serve through the API so private buckets and relative paths both work
    // on customer devices. Bytes may still live on object storage.
    const publicUrl = `/v1/media/${asset.id}/content`;
    const updated = await this.repos.media.markUploaded({
      assetId: asset.id,
      url: publicUrl,
      fileSize: body.byteLength,
    });

    // Build the grid thumbnail now, so the first buyer does not wait for it.
    if (asset.purpose === "listing_image") {
      void makeVariant(`${asset.id}:640`, body, 640);
    }

    return this.serialize(updated!);
  }

  async getAsset(
    userId: string | undefined,
    assetId: string,
    opts?: { vendorId?: string; role?: string },
  ) {
    const asset =
      (await this.repos.media.findById(assetId)) ??
      (await this.repos.media.findByStorageFilename(assetId));
    if (!asset) throw notFound("Media asset not found");

    if (isPublicCatalogMedia(asset)) {
      return this.serialize(asset);
    }

    if (opts?.role === "ADMIN") {
      return this.serialize(asset);
    }

    if (userId && asset.ownerId === userId) {
      return this.serialize(asset);
    }

    if (opts?.vendorId && asset.purpose === "payment_screenshot") {
      const payments = await this.repos.order.listPaymentsByScreenshot(assetId);
      for (const payment of payments) {
        const order = await this.repos.order.findById(payment.orderId);
        if (order?.vendorId === opts.vendorId) {
          return this.serialize(asset);
        }
      }
    }

    if (
      userId &&
      (await this.repos.messaging.userCanAccessChatMedia(userId, assetId))
    ) {
      return this.serialize(asset);
    }

    throw forbidden("Not allowed to access this media asset");
  }

  async readContent(
    userId: string | undefined,
    assetId: string,
    vendorId?: string,
    role?: string,
    size?: number,
  ) {
    // Access is checked before the thumbnail cache, never skipped by it.
    const asset = await this.getAsset(userId, assetId, { vendorId, role });
    if (asset.status !== "UPLOADED") {
      throw badRequest("Media has not been uploaded yet");
    }

    const variantKey =
      size && asset.mimeType.startsWith("image/") ? `${asset.id}:${size}` : null;
    const hit = variantKey ? cachedVariant(variantKey) : undefined;
    if (hit) {
      return { bytes: hit, mimeType: "image/webp" };
    }

    const row = await this.repos.media.findById(asset.id);
    if (!row) {
      throw notFound("Media asset not found");
    }

    const readLocal = async () => {
      const { readFile } = await import("node:fs/promises");
      return readFile(
        path.join(process.cwd(), ".media-uploads", row.storageKey),
      );
    };

    let bytes: Buffer;
    if (objectStorageConfigured(this.config)) {
      try {
        bytes = await getObject(this.config, row.storageKey);
      } catch (error) {
        // ponytail: local disk if S3 GET fails outside production (upload has the same fallback).
        // Upgrade: drop this branch once bucket credentials are always valid.
        if (this.config.apiEnv === "production") throw error;
        bytes = await readLocal();
      }
    } else {
      bytes = await readLocal();
    }

    const small = variantKey ? await makeVariant(variantKey, bytes, size!) : null;
    return small
      ? { bytes: small, mimeType: "image/webp" }
      : { bytes, mimeType: asset.mimeType };
  }

  private serialize(asset: {
    id: string;
    url: string | null;
    mimeType: string;
    fileSize: number | null;
    purpose: string;
    status: string;
    createdAt: Date;
  }) {
    return {
      id: asset.id,
      url: asset.url,
      mimeType: asset.mimeType,
      fileSize: asset.fileSize,
      purpose: asset.purpose,
      status: asset.status,
      createdAt: asset.createdAt.toISOString(),
    };
  }

  async enhanceImage(
    userId: string,
    assetId: string,
    kind?: "product" | "dish" | "service",
  ) {
    const asset = await this.repos.media.findOwnedByUser(assetId, userId);
    if (!asset) {
      throw notFound("Media asset not found");
    }
    if (!this.config.gemini.apiKey) {
      throw unprocessable(
        "Image enhancement is not configured. Set GEMINI_API_KEY.",
      );
    }
    if (asset.status !== "UPLOADED") {
      throw badRequest("Media has not been uploaded yet");
    }

    const original = await this.readContent(userId, assetId);
    const enhanced = await enhanceGroceryProductImage({
      apiUrl: this.config.gemini.apiUrl,
      apiKey: this.config.gemini.apiKey,
      bytes: original.bytes,
      mimeType: original.mimeType,
      kind: kind ?? "product",
    });
    const mimeType = ALLOWED_MIME.has(enhanced.mimeType)
      ? enhanced.mimeType
      : "image/png";
    // ponytail: Gemini 1:1 catalog PNGs stay under 8MB. Fail rather than add a compressor.
    if (enhanced.bytes.byteLength > MAX_BYTES) {
      throw unprocessable(
        "Enhanced photo is too large. Try a simpler product shot.",
      );
    }

    const intent = await this.createUploadIntent(userId, {
      purpose: "product_image",
      contentType: mimeType,
      byteSize: enhanced.bytes.byteLength,
    });
    return this.uploadContent(
      userId,
      intent.assetId,
      enhanced.bytes,
      mimeType,
    );
  }

  async deleteAsset(userId: string, assetId: string, role?: string) {
    const asset =
      (await this.repos.media.findById(assetId)) ??
      (await this.repos.media.findByStorageFilename(assetId));
    if (!asset) throw notFound("Media asset not found");
    if (role !== "ADMIN" && asset.ownerId !== userId) {
      throw forbidden("Not allowed to delete this media asset");
    }
    const urls = imageUrlVariants(asset.url ?? `/v1/media/${asset.id}/content`);
    if (await this.repos.media.isImageUrlInUse(urls)) {
      throw conflict("Media is still in use");
    }
    await this.removeStoredAsset(asset);
    return { id: asset.id, deleted: true };
  }

  async deleteUnusedByUrl(url: string | null | undefined) {
    const assetId = mediaAssetIdFromUrl(url);
    if (!assetId) return { deleted: false };
    const asset = await this.repos.media.findById(assetId);
    if (!asset) return { deleted: false };
    const urls = imageUrlVariants(url, asset.url);
    if (await this.repos.media.isImageUrlInUse(urls)) {
      return { deleted: false };
    }
    await this.removeStoredAsset(asset);
    return { deleted: true };
  }

  private async removeStoredAsset(asset: {
    id: string;
    storageKey: string;
  }) {
    if (objectStorageConfigured(this.config)) {
      try {
        await s3Fetch(this.config, "DELETE", asset.storageKey);
      } catch {
        // ponytail: local disk if S3 DELETE fails outside production.
        if (this.config.apiEnv === "production") {
          throw badRequest("Could not delete media from object storage");
        }
      }
    }
    await unlink(
      path.join(process.cwd(), ".media-uploads", asset.storageKey),
    ).catch(() => undefined);
    await this.repos.media.deleteById(asset.id);
  }
}

function imageUrlVariants(...urls: Array<string | null | undefined>) {
  const variants = new Set<string>();
  for (const url of urls) {
    if (!url?.trim()) continue;
    variants.add(url.trim());
    const publicUrl = toPublicMediaUrl(url);
    if (publicUrl) variants.add(publicUrl);
    const assetId = mediaAssetIdFromUrl(url);
    if (assetId) {
      variants.add(`/v1/media/${assetId}`);
      variants.add(`/v1/media/${assetId}/content`);
    }
  }
  return [...variants];
}

const PUBLIC_CATALOG_PURPOSES = new Set([
  "product_image",
  "profile_image",
  "vendor_banner",
  "story_video",
  "upi_qr",
  "listing_image",
]);

function isPublicCatalogMedia(asset: { status: string; purpose: string }) {
  return asset.status === "UPLOADED" && PUBLIC_CATALOG_PURPOSES.has(asset.purpose);
}

function extensionFor(mimeType: string) {
  switch (mimeType) {
    case "image/png":
      return ".png";
    case "image/webp":
      return ".webp";
    case "image/heic":
      return ".heic";
    case "image/heif":
      return ".heif";
    default:
      return ".jpg";
  }
}
