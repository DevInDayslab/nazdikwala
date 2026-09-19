import { describe, expect, it } from "bun:test";

import { mediaAssetIdFromUrl, toPublicMediaUrl } from "../src/utils/media-url.js";

describe("toPublicMediaUrl", () => {
  it("rewrites private object-storage shop images to the media API", () => {
    expect(
      toPublicMediaUrl(
        "https://t3.storageapi.dev/nazdikwala-media-mvczid6p/development/users/069925fa-4dad-4162-9dc1-d13fe8165573/vendor_banner/2f5b745a-0db6-4708-93e3-af54d6635418.jpg",
      ),
    ).toBe("/v1/media/2f5b745a-0db6-4708-93e3-af54d6635418/content");
    expect(
      toPublicMediaUrl(
        "https://t3.storageapi.dev/nazdikwala-media-mvczid6p/development/users/069925fa-4dad-4162-9dc1-d13fe8165573/upi_qr/2f5b745a-0db6-4708-93e3-af54d6635418.jpg",
      ),
    ).toBe("/v1/media/2f5b745a-0db6-4708-93e3-af54d6635418/content");
  });

  it("leaves already-public media paths and http assets alone", () => {
    expect(toPublicMediaUrl("/v1/media/abc/content")).toBe(
      "/v1/media/abc/content",
    );
    expect(
      toPublicMediaUrl(
        "https://images.unsplash.com/photo-1607083206869-4c7672e72a8a?w=800",
      ),
    ).toBe("https://images.unsplash.com/photo-1607083206869-4c7672e72a8a?w=800");
    expect(toPublicMediaUrl(null)).toBeNull();
  });
});

describe("mediaAssetIdFromUrl", () => {
  it("reads the asset id from public media paths and storage URLs", () => {
    expect(
      mediaAssetIdFromUrl(
        "/v1/media/2f5b745a-0db6-4708-93e3-af54d6635418/content",
      ),
    ).toBe("2f5b745a-0db6-4708-93e3-af54d6635418");
    expect(
      mediaAssetIdFromUrl(
        "https://t3.storageapi.dev/nazdikwala-media-mvczid6p/development/users/069925fa-4dad-4162-9dc1-d13fe8165573/profile_image/2f5b745a-0db6-4708-93e3-af54d6635418.jpg",
      ),
    ).toBe("2f5b745a-0db6-4708-93e3-af54d6635418");
    expect(mediaAssetIdFromUrl("https://example.com/photo.jpg")).toBeNull();
    expect(
      mediaAssetIdFromUrl(" /v1/media/2f5b745a-0db6-4708-93e3-af54d6635418 "),
    ).toBe("2f5b745a-0db6-4708-93e3-af54d6635418");
  });
});
