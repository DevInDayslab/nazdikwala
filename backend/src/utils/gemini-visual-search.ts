import { unprocessable } from "./errors.js";
import { sniffImageMime } from "./gemini-image.js";

export const GEMINI_VISION_URL =
  "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-flash:generateContent";

const GEMINI_TIMEOUT_MS = 20_000;
const QUOTA_RETRY_MS = 1_500;

const ALLOWED_INPUT_MIME = new Set(["image/jpeg", "image/png", "image/webp"]);

const GENERIC_FAILURE = "Couldn't identify this photo. Try text search.";
const QUOTA_FAILURE = "Visual identification is busy. Try again in a minute.";
const KEY_FAILURE =
  "Visual identification is not configured. Check GEMINI_API_KEY.";

export type VisualSearchCategory = { slug: string; name: string };

export type VisualSearchClassification = {
  categorySlug: string;
  query: string;
  labels: string[];
};

type GeminiPart = {
  text?: string;
  thought?: boolean;
};

type GeminiResponse = {
  candidates?: Array<{
    content?: { parts?: GeminiPart[] };
  }>;
};

export function visualSearchPrompt(categories: VisualSearchCategory[]): string {
  const list = categories
    .map((category) => `- ${category.slug}: ${category.name}`)
    .join("\n");
  return `You identify products for Nazdikwala, a local Indian commerce app.

Pick exactly one category slug from this closed list:
${list}

Return JSON only:
{"categorySlug":"<slug from the list>","query":"<best product name guess>","labels":["<2 to 4 short search terms>"]}

Rules:
- categorySlug must be one of the slugs above.
- query is the most specific product name you can read (brand + item), or a generic item name if the pack is unclear.
- labels are shorter search terms (brand, item type) used if the exact name is not in nearby shops.
- Do not invent a slug. If the photo is not a shoppable product or service, still pick the closest category.`;
}

export function parseVisualSearchClassification(
  payload: unknown,
  allowedSlugs: Set<string>,
): VisualSearchClassification | null {
  const body = payload as GeminiResponse;
  const text = (body?.candidates?.[0]?.content?.parts ?? [])
    .filter((part) => !part.thought && part.text)
    .map((part) => part.text!.trim())
    .join("\n")
    .trim();
  if (!text) return null;

  const jsonText = unwrapJson(text);
  let parsed: unknown;
  try {
    parsed = JSON.parse(jsonText);
  } catch {
    return null;
  }
  if (!parsed || typeof parsed !== "object") return null;

  const row = parsed as {
    categorySlug?: unknown;
    query?: unknown;
    labels?: unknown;
  };
  const categorySlug =
    typeof row.categorySlug === "string" ? row.categorySlug.trim() : "";
  if (!allowedSlugs.has(categorySlug)) return null;

  const query = typeof row.query === "string" ? row.query.trim() : "";
  const labels = Array.isArray(row.labels)
    ? row.labels
        .filter((label): label is string => typeof label === "string")
        .map((label) => label.trim())
        .filter(Boolean)
        .slice(0, 4)
    : [];

  return { categorySlug, query, labels };
}

export async function classifyVisualSearch(input: {
  apiKey: string;
  bytes: Buffer;
  mimeType: string;
  categories: VisualSearchCategory[];
}): Promise<VisualSearchClassification | null> {
  let mimeType: string;
  try {
    mimeType = sniffImageMime(input.bytes, input.mimeType);
  } catch {
    throw unprocessable("Visual search needs a JPEG, PNG, or WebP photo.");
  }
  if (!ALLOWED_INPUT_MIME.has(mimeType)) {
    throw unprocessable("Visual search needs a JPEG, PNG, or WebP photo.");
  }

  const allowedSlugs = new Set(input.categories.map((category) => category.slug));
  const payload = await postGeminiVision(input.apiKey, {
    contents: [
      {
        role: "user",
        parts: [
          {
            inlineData: {
              mimeType,
              data: input.bytes.toString("base64"),
            },
          },
          { text: visualSearchPrompt(input.categories) },
        ],
      },
    ],
    generationConfig: {
      responseMimeType: "application/json",
      temperature: 0.1,
    },
  });
  return parseVisualSearchClassification(payload, allowedSlugs);
}

function unwrapJson(text: string): string {
  const fenced = text.match(/```(?:json)?\s*([\s\S]*?)```/i);
  return (fenced?.[1] ?? text).trim();
}

function messageForVisionHttp(status: number): string {
  if (status === 429) return QUOTA_FAILURE;
  if (status === 401 || status === 403) return KEY_FAILURE;
  return GENERIC_FAILURE;
}

function truncateGeminiError(text: string): string {
  return text
    .replace(/"data"\s*:\s*"[^"]{20,}"/g, '"data":"[omitted]"')
    .slice(0, 500);
}

async function postGeminiVision(apiKey: string, body: unknown): Promise<unknown> {
  const send = () =>
    fetch(GEMINI_VISION_URL, {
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
      throw unprocessable("Couldn't identify this photo. Try again.");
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
      `gemini visual search HTTP ${response.status}: ${truncateGeminiError(text)}`,
    );
    throw unprocessable(messageForVisionHttp(response.status));
  }
  return response.json();
}
