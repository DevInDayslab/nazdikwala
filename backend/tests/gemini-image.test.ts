import { describe, expect, it } from "bun:test";

import { AppError } from "../src/utils/errors.js";
import {
  DISH_THUMBNAIL_PROMPT,
  GEMINI_IMAGE_URL,
  GEMINI_LITE_IMAGE_URL,
  GROCERY_THUMBNAIL_PROMPT,
  inspectGeminiImageResponse,
  liteFallbackUrl,
  messageForGeminiHttp,
  parseGeminiImageResponse,
  sniffImageMime,
} from "../src/utils/gemini-image.js";

describe("grocery thumbnail Gemini helper", () => {
  it("asks Gemini to always generate an edited grocery catalog image", () => {
    expect(GROCERY_THUMBNAIL_PROMPT).toContain("grocery");
    expect(GROCERY_THUMBNAIL_PROMPT).toContain("kirana");
    expect(GROCERY_THUMBNAIL_PROMPT).toContain("Identity lock");
    expect(GROCERY_THUMBNAIL_PROMPT).toContain("Text lock");
    expect(GROCERY_THUMBNAIL_PROMPT).toContain("same physical product");
    expect(GROCERY_THUMBNAIL_PROMPT).toContain("hallucinate");
    expect(GROCERY_THUMBNAIL_PROMPT).toContain("catalog thumbnail");
    expect(GROCERY_THUMBNAIL_PROMPT).toContain("DSLR");
    expect(GROCERY_THUMBNAIL_PROMPT).toContain("Always generate a new image");
    expect(GROCERY_THUMBNAIL_PROMPT).toContain("Generate one photorealistic product image now");
  });

  it("uses a dish prompt for restaurant catalog photos", () => {
    expect(DISH_THUMBNAIL_PROMPT).toContain("food");
    expect(DISH_THUMBNAIL_PROMPT).toContain("catalog thumbnail");
  });

  it("sniffs jpeg/png/webp from magic bytes even if the upload says jpeg", () => {
    const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xd9]);
    const png = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
    const webp = Buffer.from("RIFF....WEBP", "ascii");
    expect(sniffImageMime(jpeg, "image/png")).toBe("image/jpeg");
    expect(sniffImageMime(png, "image/jpeg")).toBe("image/png");
    expect(sniffImageMime(webp, "image/jpeg")).toBe("image/webp");
  });

  it("extracts inline image bytes from generateContent JSON", () => {
    const png = Buffer.from([0x89, 0x50, 0x4e, 0x47]);
    const parsed = parseGeminiImageResponse({
      candidates: [
        {
          finishReason: "STOP",
          content: {
            parts: [
              {
                inlineData: {
                  mimeType: "image/png",
                  data: png.toString("base64"),
                },
              },
            ],
          },
        },
      ],
    });
    expect(parsed.mimeType).toBe("image/png");
    expect(parsed.bytes.equals(png)).toBe(true);
  });

  it("reads snake_case inline_data parts", () => {
    const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xd9]);
    const parsed = parseGeminiImageResponse({
      candidates: [
        {
          finish_reason: "STOP",
          content: {
            parts: [
              {
                inline_data: {
                  mime_type: "image/jpeg",
                  data: jpeg.toString("base64"),
                },
              },
            ],
          },
        },
      ],
    });
    expect(parsed.mimeType).toBe("image/jpeg");
    expect(parsed.bytes.equals(jpeg)).toBe(true);
  });

  it("treats text-only and IMAGE_OTHER misses as retryable, safety as blocked", () => {
    const textOnly = inspectGeminiImageResponse({
      candidates: [
        {
          finishReason: "STOP",
          content: { parts: [{ text: "here is your photo" }] },
        },
      ],
    });
    const noImage = inspectGeminiImageResponse({
      candidates: [{ finishReason: "NO_IMAGE", content: { parts: [] } }],
    });
    const other = inspectGeminiImageResponse({
      candidates: [{ finishReason: "IMAGE_OTHER", content: { parts: [] } }],
    });
    const empty = inspectGeminiImageResponse({ candidates: [] });
    const blocked = inspectGeminiImageResponse({
      promptFeedback: { blockReason: "SAFETY" },
    });
    const safetyFinish = inspectGeminiImageResponse({
      candidates: [{ finishReason: "IMAGE_SAFETY", content: { parts: [] } }],
    });

    expect(textOnly).toEqual({ image: null, blocked: false, retryable: true });
    expect(noImage.retryable).toBe(true);
    expect(other.retryable).toBe(true);
    expect(empty.retryable).toBe(true);
    expect(blocked).toEqual({ image: null, blocked: true, retryable: false });
    expect(safetyFinish.blocked).toBe(true);

    try {
      parseGeminiImageResponse({ candidates: [] });
      throw new Error("expected throw");
    } catch (error) {
      expect(error).toBeInstanceOf(AppError);
      expect((error as AppError).statusCode).toBe(422);
      expect((error as AppError).message).not.toContain("clearer product shot");
    }
  });

  it("prefers the last non-thought image over interim thought images", () => {
    const draft = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x00]);
    const finalPng = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0xff]);
    const parsed = parseGeminiImageResponse({
      candidates: [
        {
          finishReason: "STOP",
          content: {
            parts: [
              {
                thought: true,
                inlineData: {
                  mimeType: "image/png",
                  data: draft.toString("base64"),
                },
              },
              {
                inlineData: {
                  mimeType: "image/png",
                  data: finalPng.toString("base64"),
                },
              },
            ],
          },
        },
      ],
    });
    expect(parsed.bytes.equals(finalPng)).toBe(true);
  });

  it("uses the last thought image when that is the only output", () => {
    const first = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x01]);
    const last = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x02]);
    const parsed = parseGeminiImageResponse({
      candidates: [
        {
          finishReason: "STOP",
          content: {
            parts: [
              {
                thought: true,
                inlineData: {
                  mimeType: "image/png",
                  data: first.toString("base64"),
                },
              },
              {
                thought: true,
                inlineData: {
                  mimeType: "image/png",
                  data: last.toString("base64"),
                },
              },
            ],
          },
        },
      ],
    });
    expect(parsed.bytes.equals(last)).toBe(true);
  });

  it("maps Gemini HTTP status to vendor-safe messages", () => {
    expect(messageForGeminiHttp(429)).toContain("busy");
    expect(messageForGeminiHttp(403)).toContain("GEMINI_API_KEY");
    expect(messageForGeminiHttp(401)).toContain("GEMINI_API_KEY");
    expect(messageForGeminiHttp(404)).toContain("unavailable");
    expect(messageForGeminiHttp(500)).toBe("Could not enhance this photo. Try again.");
  });

  it("falls back to Gemini 3.1 Flash Lite only for the default image model URL", () => {
    expect(liteFallbackUrl(GEMINI_IMAGE_URL)).toBe(GEMINI_LITE_IMAGE_URL);
    expect(liteFallbackUrl("https://example.test/mock-gemini")).toBe(null);
  });
});
