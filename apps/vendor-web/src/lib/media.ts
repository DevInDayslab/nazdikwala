import { apiRequest, API_BASE, resolveMediaUrl } from "./api-client";
import { getStoredAccessToken } from "./auth-storage";

function sniffUploadImageMime(bytes: Uint8Array) {
  if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    return "image/jpeg";
  }
  if (
    bytes.length >= 8 &&
    bytes[0] === 0x89 &&
    bytes[1] === 0x50 &&
    bytes[2] === 0x4e &&
    bytes[3] === 0x47
  ) {
    return "image/png";
  }
  if (
    bytes.length >= 12 &&
    String.fromCharCode(...bytes.slice(0, 4)) === "RIFF" &&
    String.fromCharCode(...bytes.slice(8, 12)) === "WEBP"
  ) {
    return "image/webp";
  }
  return bytes[0] ? "image/jpeg" : "application/octet-stream";
}

export async function uploadImageFile(file: File, purpose: string) {
  const buffer = await file.arrayBuffer();
  const bytes = new Uint8Array(buffer);
  const contentType = file.type || sniffUploadImageMime(bytes);

  const intent = await apiRequest<{ assetId?: string; uploadUrl?: string }>(
    "/media/upload-intents",
    {
      method: "POST",
      body: {
        purpose,
        contentType,
        byteSize: bytes.byteLength,
      },
    },
  );

  const uploadPath = intent.uploadUrl ?? "";
  if (!uploadPath) {
    throw new Error("Upload URL missing from media intent");
  }

  const origin = API_BASE.replace(/\/v1\/?$/, "");
  const uploadUrl = uploadPath.startsWith("http")
    ? uploadPath
    : `${origin}${uploadPath.startsWith("/") ? "" : "/"}${uploadPath}`;

  const token = getStoredAccessToken();
  const response = await fetch(uploadUrl, {
    method: "PUT",
    headers: {
      "Content-Type": contentType,
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: buffer,
  });

  let uploaded: { url?: string } = {};
  const contentTypeHeader = response.headers.get("content-type");
  if (contentTypeHeader?.includes("application/json")) {
    uploaded = (await response.json()) as { url?: string };
  }
  if (!response.ok) {
    throw new Error("Could not upload image");
  }

  const rawUrl = uploaded.url ?? uploadPath;
  return {
    url: resolveMediaUrl(rawUrl) ?? rawUrl,
    assetId: intent.assetId ?? "",
  };
}
