import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
import { randomUUID } from "node:crypto";

import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import { badRequest, forbidden, notFound, unprocessable } from "../utils/errors.js";
import { objectStorageUrl, s3Fetch } from "../utils/s3.js";

const ALLOWED_MIME = new Set([
  "image/jpeg",
  "image/png",
  "image/webp",
  "image/heic",
  "image/heif",
]);

const MAX_BYTES = 8 * 1024 * 1024;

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
        | "generic";
      contentType: string;
      byteSize?: number;
    },
  ) {
    if (!ALLOWED_MIME.has(input.contentType)) {
      throw badRequest("Unsupported media content type");
    }
    if (input.byteSize != null && input.byteSize > MAX_BYTES) {
      throw badRequest("File exceeds maximum allowed size of 8MB");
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
    if (body.byteLength > MAX_BYTES) {
      throw badRequest("File exceeds maximum allowed size of 8MB");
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

    const publicUrl = usedObjectStorage
      ? objectStorageUrl(this.config, asset.storageKey)
      : `/v1/media/${asset.id}/content`;
    const updated = await this.repos.media.markUploaded({
      assetId: asset.id,
      url: publicUrl,
      fileSize: body.byteLength,
    });

    return this.serialize(updated!);
  }

  async getAsset(
    userId: string | undefined,
    assetId: string,
    opts?: { vendorId?: string; role?: string },
  ) {
    const asset = await this.repos.media.findById(assetId);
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
  ) {
    const asset = await this.getAsset(userId, assetId, { vendorId, role });
    if (asset.status !== "UPLOADED") {
      throw badRequest("Media has not been uploaded yet");
    }

    const row = await this.repos.media.findById(assetId);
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

    return {
      bytes,
      mimeType: asset.mimeType,
    };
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

  async enhanceImage(userId: string, assetId: string) {
    const asset = await this.repos.media.findOwnedByUser(assetId, userId);
    if (!asset) {
      throw notFound("Media asset not found");
    }
    if (!this.config.imageEnhance.apiUrl || !this.config.imageEnhance.apiKey) {
      throw unprocessable(
        "Image enhancement is not configured. Set IMAGE_ENHANCE_API_URL and IMAGE_ENHANCE_API_KEY.",
      );
    }
    throw unprocessable(
      "Image enhancement provider is configured but not yet connected.",
    );
  }
}

const PUBLIC_CATALOG_PURPOSES = new Set([
  "product_image",
  "profile_image",
  "vendor_banner",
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
