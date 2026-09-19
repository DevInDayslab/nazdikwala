import { describe, expect, it } from "bun:test";

import type { Env } from "../src/config/env.js";
import type { Repositories } from "../src/repositories/index.js";
import type { MediaService } from "../src/services/media.service.js";
import { VisualSearchService } from "../src/services/platform.service.js";

describe("VisualSearchService", () => {
  it("returns providerAvailable false when GEMINI_API_KEY is unset", async () => {
    const service = new VisualSearchService(
      {} as Repositories,
      { gemini: { apiKey: "", apiUrl: "" } } as Env,
      {} as MediaService,
    );
    const result = await service.identify("user-1", {
      imageAssetId: "asset-1",
      lat: 23.25,
      lng: 77.41,
      radiusMeters: 5000,
    });
    expect(result.providerAvailable).toBe(false);
    expect(result.matches).toEqual([]);
    expect(result.message).toContain("GEMINI_API_KEY");
  });
});
