import { AppError, unprocessable } from "./errors.js";

export const GEMINI_IMAGE_URL =
  "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-flash-image:generateContent";

export const GEMINI_LITE_IMAGE_URL =
  "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-flash-lite-image:generateContent";

const GEMINI_TIMEOUT_MS = 55_000;
const QUOTA_RETRY_MS = 1_500;

const ALLOWED_INPUT_MIME = new Set([
  "image/jpeg",
  "image/png",
  "image/webp",
]);

export const GROCERY_THUMBNAIL_PROMPT = `Edit this product photo and generate an updated square catalog thumbnail for Nazdikwala, a grocery and kirana delivery app in India.

Always generate a new image. If the source is already a professional studio pack shot, still output a 1:1 catalog thumbnail of the same pack with even lighting and a clean off-white background.

Identity lock:
- Keep the exact same physical product, SKU, pack shape, brand, variant, size, and printed artwork.
- Do not replace, invent, duplicate, or remove the product.
- Do not change pack color, flavor variant, or quantity.

Text lock:
- Keep existing label text. Sharpen it so brand name, flavor, weight/volume, MRP, FSSAI, and other printed copy stay readable.
- Never rewrite, translate, add, or hallucinate text, logos, barcodes, or certification marks.
- If a letter is unreadable, leave it as photographed — do not guess.

Clean-up:
- Remove clutter, dirty walls, shop shelves, hands, extra SKUs, handwritten price stickers, and harsh shadows.
- Place the product on a neutral off-white seamless studio background.
- Keep the product fully in frame with a modest margin. Do not crop labels.

Look:
- Photorealistic grocery e-commerce shot as if taken on a DSLR in even daylight.
- Accurate white balance, true-to-life pack colors, sharp focus, soft studio lighting.
- Square 1:1 composition, product centered.

Forbid:
- Watermarks, app chrome, badges, banners, people, props, fake reflections that change the pack, extra products.

Generate one photorealistic product image now.`;

const RETRY_PROMPT =
  "Update this grocery product photo. Generate a square 1:1 catalog thumbnail of the same pack on a clean off-white background. Keep brand, variant, size, and all printed label text unchanged. Output an image.";

export const DISH_THUMBNAIL_PROMPT = `Edit this food photo and generate an updated square catalog thumbnail for Nazdikwala, a local Indian food delivery app.

Always generate a new image. If the source is already a plated restaurant shot, still output a 1:1 catalog thumbnail of the same dish with even lighting and a clean off-white or dark restaurant-neutral background.

Identity lock:
- Keep the exact same dish, ingredients that are visible, garnish, and plating.
- Do not replace chicken with paneer or invent extra sides.
- Do not change veg/non-veg character of the dish.

Clean-up:
- Remove clutter, dirty tables, hands, extra plates, handwritten price stickers, and harsh shadows.
- Keep the dish fully in frame with a modest margin.

Look:
- Photorealistic Indian restaurant food photography, true-to-life colors, sharp focus.
- Square 1:1 composition, dish centered.

Forbid:
- Watermarks, app chrome, badges, banners, people, fake logos.

Generate one photorealistic dish image now.`;

const DISH_RETRY_PROMPT =
  "Update this food photo. Generate a square 1:1 catalog thumbnail of the same dish on a clean background. Keep the dish identity unchanged. Output an image.";

const GENERIC_FAILURE = "Could not enhance this photo. Try again.";
const QUOTA_FAILURE =
  "Image enhancement is busy. Try again in a minute.";
const KEY_FAILURE =
  "Image enhancement is not configured. Check GEMINI_API_KEY.";
const MODEL_FAILURE =
  "Image enhancement model is unavailable. Try again later.";

type InlineImage = {
  mimeType?: string;
  mime_type?: string;
  data?: string;
};

type GeminiPart = {
  text?: string;
  thought?: boolean;
  inlineData?: InlineImage;
  inline_data?: InlineImage;
};

type GeminiResponse = {
  promptFeedback?: { blockReason?: string; block_reason?: string };
  candidates?: Array<{
    finishReason?: string;
    finish_reason?: string;
    content?: { parts?: GeminiPart[] };
  }>;
};

export function sniffImageMime(bytes: Buffer, fallback: string): string {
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
    bytes.toString("ascii", 0, 4) === "RIFF" &&
    bytes.toString("ascii", 8, 12) === "WEBP"
  ) {
    return "image/webp";
  }
  if (bytes.length >= 12 && bytes.toString("ascii", 4, 8) === "ftyp") {
    throw unprocessable(
      "Enhancement needs a JPEG, PNG, or WebP product photo.",
    );
  }
  return ALLOWED_INPUT_MIME.has(fallback) ? fallback : "image/jpeg";
}

function isSafetyFinish(reason: string) {
  return (
    /SAFETY|BLOCK|RECITATION|PROHIBITED/i.test(reason) &&
    !/NO_IMAGE/i.test(reason)
  );
}

function decodeInlineImage(part: GeminiPart): {
  bytes: Buffer;
  mimeType: string;
} | null {
  const inline = part.inlineData ?? part.inline_data;
  const data = inline?.data?.trim();
  if (!data) return null;
  const mimeType = inline?.mimeType ?? inline?.mime_type ?? "image/png";
  return {
    bytes: Buffer.from(data, "base64"),
    mimeType: mimeType.startsWith("image/") ? mimeType : "image/png",
  };
}

function inlineImageFromParts(parts: GeminiPart[]): {
  bytes: Buffer;
  mimeType: string;
} | null {
  let last: { bytes: Buffer; mimeType: string } | null = null;
  let lastNonThought: { bytes: Buffer; mimeType: string } | null = null;
  for (const part of parts) {
    const image = decodeInlineImage(part);
    if (!image) continue;
    last = image;
    if (!part.thought) lastNonThought = image;
  }
  return lastNonThought ?? last;
}

export function inspectGeminiImageResponse(payload: unknown): {
  image: { bytes: Buffer; mimeType: string } | null;
  blocked: boolean;
  retryable: boolean;
} {
  const body = payload as GeminiResponse;
  const blockReason =
    body?.promptFeedback?.blockReason ?? body?.promptFeedback?.block_reason;
  if (blockReason) {
    return { image: null, blocked: true, retryable: false };
  }

  const candidate = body?.candidates?.[0];
  if (!candidate) {
    return { image: null, blocked: false, retryable: true };
  }

  const finishReason = candidate.finishReason ?? candidate.finish_reason ?? "";
  if (isSafetyFinish(finishReason)) {
    return { image: null, blocked: true, retryable: false };
  }

  const image = inlineImageFromParts(candidate.content?.parts ?? []);
  if (image) {
    return { image, blocked: false, retryable: false };
  }
  return { image: null, blocked: false, retryable: true };
}

export function parseGeminiImageResponse(payload: unknown): {
  bytes: Buffer;
  mimeType: string;
} {
  const inspected = inspectGeminiImageResponse(payload);
  if (inspected.image) return inspected.image;
  throw unprocessable(GENERIC_FAILURE);
}

export function messageForGeminiHttp(status: number): string {
  if (status === 429) return QUOTA_FAILURE;
  if (status === 401 || status === 403) return KEY_FAILURE;
  if (status === 404) return MODEL_FAILURE;
  return GENERIC_FAILURE;
}

export function liteFallbackUrl(apiUrl: string): string | null {
  if (
    apiUrl === GEMINI_IMAGE_URL ||
    apiUrl.includes("models/gemini-3.1-flash-image:")
  ) {
    return GEMINI_LITE_IMAGE_URL;
  }
  return null;
}

function truncateGeminiError(text: string): string {
  return text
    .replace(/"data"\s*:\s*"[^"]{20,}"/g, '"data":"[omitted]"')
    .slice(0, 500);
}

function isQuotaFailure(error: unknown) {
  return error instanceof AppError && error.message === QUOTA_FAILURE;
}

function requestBody(prompt: string, mimeType: string, data: string) {
  return {
    contents: [
      {
        role: "user",
        parts: [
          { inlineData: { mimeType, data } },
          { text: prompt },
        ],
      },
    ],
    generationConfig: {
      responseModalities: ["TEXT", "IMAGE"],
      imageConfig: { aspectRatio: "1:1", imageSize: "1K" },
      thinkingConfig: { thinkingLevel: "minimal" },
    },
  };
}

async function postGemini(
  apiUrl: string,
  apiKey: string,
  body: unknown,
): Promise<unknown> {
  const send = () =>
    fetch(apiUrl, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-goog-api-key": apiKey,
      },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(GEMINI_TIMEOUT_MS),
    });

  let response: Response;
  try {
    response = await send();
  } catch (error) {
    if (error instanceof Error && error.name === "TimeoutError") {
      throw unprocessable("Enhancement took too long. Try again.");
    }
    throw unprocessable(GENERIC_FAILURE);
  }

  // ponytail: one short 429 retry covers per-minute Gemini limits; daily quota still fails after this.
  if (response.status === 429) {
    await new Promise((resolve) => setTimeout(resolve, QUOTA_RETRY_MS));
    try {
      response = await send();
    } catch {
      throw unprocessable(QUOTA_FAILURE);
    }
  }

  if (!response.ok) {
    const text = await response.text().catch(() => "");
    console.warn(
      `gemini image enhance HTTP ${response.status}: ${truncateGeminiError(text)}`,
    );
    throw unprocessable(messageForGeminiHttp(response.status));
  }
  return response.json();
}

async function generateOnce(
  apiUrl: string,
  apiKey: string,
  prompt: string,
  mimeType: string,
  data: string,
) {
  return inspectGeminiImageResponse(
    await postGemini(apiUrl, apiKey, requestBody(prompt, mimeType, data)),
  );
}

async function generateWithLiteFallback(
  apiUrl: string,
  apiKey: string,
  prompt: string,
  mimeType: string,
  data: string,
) {
  try {
    return await generateOnce(apiUrl, apiKey, prompt, mimeType, data);
  } catch (error) {
    const liteUrl = liteFallbackUrl(apiUrl);
    if (!liteUrl || !isQuotaFailure(error)) throw error;
    return generateOnce(liteUrl, apiKey, prompt, mimeType, data);
  }
}

export async function enhanceGroceryProductImage(input: {
  apiUrl: string;
  apiKey: string;
  bytes: Buffer;
  mimeType: string;
  kind?: "product" | "dish" | "service";
}): Promise<{ bytes: Buffer; mimeType: string }> {
  const mimeType = sniffImageMime(input.bytes, input.mimeType);
  if (!ALLOWED_INPUT_MIME.has(mimeType)) {
    throw unprocessable(
      "Enhancement needs a JPEG, PNG, or WebP product photo.",
    );
  }

  const dish = input.kind === "dish";
  const prompt = dish ? DISH_THUMBNAIL_PROMPT : GROCERY_THUMBNAIL_PROMPT;
  const retryPrompt = dish ? DISH_RETRY_PROMPT : RETRY_PROMPT;

  const data = input.bytes.toString("base64");
  const first = await generateWithLiteFallback(
    input.apiUrl,
    input.apiKey,
    prompt,
    mimeType,
    data,
  );
  if (first.image) return first.image;
  if (first.blocked) throw unprocessable(GENERIC_FAILURE);

  const second = await generateWithLiteFallback(
    input.apiUrl,
    input.apiKey,
    retryPrompt,
    mimeType,
    data,
  );
  if (second.image) return second.image;
  throw unprocessable(GENERIC_FAILURE);
}
