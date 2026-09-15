import { describe, expect, it } from "bun:test";

import {
  chatMediaPreview,
  decodeChatMedia,
  encodeChatMedia,
} from "../src/utils/chat-media.js";

describe("chat media encoding", () => {
  it("round-trips a captioned photo", () => {
    const stored = encodeChatMedia({
      assetId: "11111111-1111-1111-1111-111111111111",
      url: "/v1/media/11111111-1111-1111-1111-111111111111/content",
      caption: "Bill copy",
    });
    expect(decodeChatMedia(stored)).toEqual({
      body: "Bill copy",
      mediaAssetId: "11111111-1111-1111-1111-111111111111",
      mediaUrl: "/v1/media/11111111-1111-1111-1111-111111111111/content",
    });
    expect(chatMediaPreview(stored)).toBe("Bill copy");
  });

  it("uses Photo as the inbox preview when there is no caption", () => {
    const stored = encodeChatMedia({
      assetId: "11111111-1111-1111-1111-111111111111",
      url: "https://cdn.example/photo.jpg",
    });
    expect(decodeChatMedia(stored).body).toBe("");
    expect(chatMediaPreview(stored)).toBe("Photo");
  });
});
