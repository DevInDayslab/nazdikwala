import { describe, expect, it } from "bun:test";

import {
  parseVisualSearchClassification,
  visualSearchPrompt,
} from "../src/utils/gemini-visual-search.js";

const allowed = new Set(["grocery-kirana", "pharmacy-chemist"]);

function geminiText(text: string, extraParts: unknown[] = []) {
  return {
    candidates: [
      {
        content: {
          parts: [...extraParts, { text }],
        },
      },
    ],
  };
}

describe("parseVisualSearchClassification", () => {
  it("reads JSON from Gemini text", () => {
    const parsed = parseVisualSearchClassification(
      geminiText(
        JSON.stringify({
          categorySlug: "grocery-kirana",
          query: "Amul Taaza Toned Milk",
          labels: ["amul taaza", "milk"],
        }),
      ),
      allowed,
    );
    expect(parsed).toEqual({
      categorySlug: "grocery-kirana",
      query: "Amul Taaza Toned Milk",
      labels: ["amul taaza", "milk"],
    });
  });

  it("unwraps fenced JSON", () => {
    const parsed = parseVisualSearchClassification(
      geminiText(
        '```json\n{"categorySlug":"pharmacy-chemist","query":"Dove shampoo","labels":["dove","shampoo"]}\n```',
      ),
      allowed,
    );
    expect(parsed?.categorySlug).toBe("pharmacy-chemist");
    expect(parsed?.query).toBe("Dove shampoo");
  });

  it("rejects a slug that is not in the closed category list", () => {
    const parsed = parseVisualSearchClassification(
      geminiText(
        JSON.stringify({
          categorySlug: "not-a-real-category",
          query: "soap",
          labels: ["soap"],
        }),
      ),
      allowed,
    );
    expect(parsed).toBeNull();
  });

  it("ignores thought parts", () => {
    const parsed = parseVisualSearchClassification(
      geminiText(
        JSON.stringify({
          categorySlug: "grocery-kirana",
          query: "atta",
          labels: ["atta"],
        }),
        [{ thought: true, text: '{"categorySlug":"not-a-real-category"}' }],
      ),
      allowed,
    );
    expect(parsed?.categorySlug).toBe("grocery-kirana");
  });
});

describe("visualSearchPrompt", () => {
  it("lists the closed category slugs", () => {
    const prompt = visualSearchPrompt([
      { slug: "grocery-kirana", name: "Grocery & Kirana" },
    ]);
    expect(prompt).toContain("grocery-kirana");
    expect(prompt).toContain("Grocery & Kirana");
    expect(prompt).toContain("JSON only");
  });
});
