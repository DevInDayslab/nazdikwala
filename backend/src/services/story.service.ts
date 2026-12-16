import type { StoryOverlay } from "../db/schema/stories.js";
import type { Repositories } from "../repositories/index.js";
import { notFound, unprocessable } from "../utils/errors.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import { toPublicMediaUrl } from "../utils/media-url.js";

const STORY_LIFETIME_MS = 24 * 60 * 60 * 1000;
const MAX_ACTIVE_STORIES = 10;
import { SEARCH_LOCALITY_RADIUS_METERS } from "./discovery.service.js";

export type CreateStoryInput =
  | { type: "text"; text: string; bgColor: string; overlays?: StoryOverlay[] }
  | { type: "image"; imageUrl: string; text?: string; overlays?: StoryOverlay[] }
  | { type: "video"; videoUrl: string; durationMs?: number; text?: string; overlays?: StoryOverlay[] };

type StoryRow = Awaited<
  ReturnType<Repositories["story"]["listActiveForVendor"]>
>[number];

function serializeStory(story: StoryRow) {
  return {
    id: story.id,
    type: story.type,
    text: story.text,
    bgColor: story.bgColor,
    overlays: story.overlays ?? [],
    videoDurationMs: story.type === "video" ? story.videoDurationMs : null,
    imageUrl: story.type === "image" ? toPublicMediaUrl(story.imageUrl) : null,
    // Videos live in the same column as photos.
    videoUrl: story.type === "video" ? toPublicMediaUrl(story.imageUrl) : null,
    createdAt: story.createdAt.toISOString(),
    expiresAt: story.expiresAt.toISOString(),
  };
}

export class StoryService {
  constructor(private readonly repos: Repositories) {}

  private async ownShop(userId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) throw notFound("Shop not found");
    return vendor;
  }

  async create(userId: string, input: CreateStoryInput) {
    const vendor = await this.ownShop(userId);
    if (vendor.verificationStatus !== "VERIFIED") {
      throw unprocessable("Vendor must be verified before posting stories");
    }
    if (
      (await this.repos.story.countActive(vendor.id)) >= MAX_ACTIVE_STORIES
    ) {
      throw unprocessable(
        `You can have ${MAX_ACTIVE_STORIES} stories at a time. Delete one first.`,
      );
    }
    const story = await this.repos.story.create({
      vendorId: vendor.id,
      type: input.type,
      text: input.text?.trim() || null,
      bgColor: input.type === "text" ? input.bgColor : null,
      overlays: input.overlays?.length ? input.overlays : null,
      videoDurationMs: input.type === "video" ? (input.durationMs ?? null) : null,
      imageUrl:
        input.type === "image"
          ? input.imageUrl
          : input.type === "video"
            ? input.videoUrl
            : null,
      expiresAt: new Date(Date.now() + STORY_LIFETIME_MS),
    });
    return serializeStory(story);
  }

  async listOwn(userId: string) {
    const vendor = await this.ownShop(userId);
    const rows = await this.repos.story.listActiveForVendor(vendor.id);
    return rows.map(serializeStory);
  }

  async delete(userId: string, storyId: string) {
    const vendor = await this.ownShop(userId);
    if (!(await this.repos.story.delete(vendor.id, storyId))) {
      throw notFound("Story not found");
    }
    return { deleted: true };
  }

  /**
   * Stories grouped by shop, the freshest shop first. Following shows the
   * user's favourites wherever they are; Explore shows shops within range.
   */
  async feed(input: {
    userId?: string;
    following?: boolean;
    lat?: number;
    lng?: number;
    radiusMeters?: number;
  }) {
    if (input.following && !input.userId) return [];
    const rows = await this.repos.story.listActive(
      input.following ? input.userId : undefined,
    );
    const { lat, lng, radiusMeters = SEARCH_LOCALITY_RADIUS_METERS } =
      input;
    const shops = new Map<
      string,
      {
        vendorId: string;
        vendorName: string;
        imageUrl: string | null;
        stories: ReturnType<typeof serializeStory>[];
      }
    >();
    for (const { story, vendor } of rows) {
      if (
        !input.following &&
        lat != null &&
        lng != null &&
        haversineDistanceMeters(
          lat,
          lng,
          Number(vendor.latitude),
          Number(vendor.longitude),
        ) > radiusMeters
      ) {
        continue;
      }
      const shop = shops.get(vendor.id) ?? {
        vendorId: vendor.id,
        vendorName: vendor.name,
        imageUrl: toPublicMediaUrl(vendor.imageUrl ?? vendor.coverImageUrl),
        stories: [],
      };
      shop.stories.push(serializeStory(story));
      shops.set(vendor.id, shop);
    }
    return [...shops.values()].sort((a, b) =>
      b.stories.at(-1)!.createdAt.localeCompare(a.stories.at(-1)!.createdAt),
    );
  }
}
