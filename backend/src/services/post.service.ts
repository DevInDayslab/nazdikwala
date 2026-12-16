import type { Repositories } from "../repositories/index.js";
import { notFound, unprocessable } from "../utils/errors.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import { toPublicMediaUrl } from "../utils/media-url.js";

const MAX_IMAGES = 10;

type PostRow = NonNullable<
  Awaited<ReturnType<Repositories["post"]["findById"]>>
>;

function serializePost(
  row: PostRow,
  extra: { liked: boolean; distanceMeters?: number | null },
) {
  const { post, vendor, categoryName } = row;
  return {
    id: post.id,
    caption: post.caption,
    imageUrls: post.imageUrls
      .map((url) => toPublicMediaUrl(url))
      .filter((url): url is string => Boolean(url)),
    likeCount: post.likeCount,
    liked: extra.liked,
    createdAt: post.createdAt.toISOString(),
    distanceMeters: extra.distanceMeters ?? null,
    vendor: {
      id: vendor.id,
      name: vendor.name,
      imageUrl: toPublicMediaUrl(vendor.imageUrl ?? vendor.coverImageUrl),
      category: categoryName ?? vendor.customCategoryLabel ?? null,
    },
  };
}
import { SEARCH_LOCALITY_RADIUS_METERS } from "./discovery.service.js";

export class PostService {
  constructor(private readonly repos: Repositories) {}

  private async ownShop(userId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) throw notFound("Shop not found");
    return vendor;
  }

  async create(
    userId: string,
    input: { caption: string; imageUrls: string[] },
  ) {
    const vendor = await this.ownShop(userId);
    if (vendor.verificationStatus !== "VERIFIED") {
      throw unprocessable("Vendor must be verified before posting");
    }
    if (input.imageUrls.length < 1 || input.imageUrls.length > MAX_IMAGES) {
      throw unprocessable(`A post needs 1 to ${MAX_IMAGES} photos`);
    }
    const post = await this.repos.post.create({
      vendorId: vendor.id,
      caption: input.caption.trim(),
      imageUrls: input.imageUrls,
    });
    const row = await this.repos.post.findById(post.id);
    return serializePost(row!, { liked: false });
  }

  async listOwn(userId: string) {
    const vendor = await this.ownShop(userId);
    const rows = await this.repos.post.listForVendor(vendor.id);
    return rows.map((row) => serializePost(row, { liked: false }));
  }

  async delete(userId: string, postId: string) {
    const vendor = await this.ownShop(userId);
    if (!(await this.repos.post.delete(vendor.id, postId))) {
      throw notFound("Post not found");
    }
    return { deleted: true };
  }

  /**
   * The feed: recent posts of shops in range, ranked the way most social feeds
   * are. Each post scores its "interest" divided by a time decay, so fresh
   * posts rise and old ones sink:
   *
   *   score = interest * nearness / (ageHours + 2) ^ 1.5
   *
   * interest starts at 1 and grows with likes (logarithmic, so one viral post
   * cannot bury the rest), +1.5 for a shop the user follows, +0.75 for a shop
   * whose posts they liked before. nearness is 1 at the door and halves at
   * about 3 km. A last pass keeps one shop from taking consecutive slots.
   * Without a signed-in user everything is the same except the personal terms.
   */
  async feed(input: {
    userId?: string;
    lat?: number;
    lng?: number;
    radiusMeters?: number;
    limit?: number;
    offset?: number;
  }) {
    const { lat, lng, radiusMeters = SEARCH_LOCALITY_RADIUS_METERS } =
      input;
    const limit = Math.min(input.limit ?? 20, 50);
    const offset = input.offset ?? 0;
    const [rows, affinity] = await Promise.all([
      this.repos.post.listCandidates(
        30,
        300,
        lat != null && lng != null ? { lat, lng, radiusMeters } : undefined,
      ),
      input.userId
        ? this.repos.post.affinity(input.userId)
        : Promise.resolve({
            followed: new Set<string>(),
            liked: new Set<string>(),
          }),
    ]);
    const now = Date.now();
    const scored = rows
      .map((row) => {
        const distance =
          lat != null && lng != null
            ? haversineDistanceMeters(
                lat,
                lng,
                Number(row.vendor.latitude),
                Number(row.vendor.longitude),
              )
            : null;
        const ageHours = Math.max(0, (now - row.post.createdAt.getTime()) / 3.6e6);
        const interest =
          1 +
          0.5 * Math.log1p(row.post.likeCount) +
          (affinity.followed.has(row.vendor.id) ? 1.5 : 0) +
          (affinity.liked.has(row.vendor.id) ? 0.75 : 0);
        const nearness = distance == null ? 1 : 1 / (1 + distance / 3000);
        const score = (interest * nearness) / Math.pow(ageHours + 2, 1.5);
        return { row, distance, score };
      })
      .filter((p) => p.distance == null || p.distance <= radiusMeters)
      .sort((a, b) => b.score - a.score);

    // Spread shops out: a shop's next post waits behind another shop's.
    const ranked: typeof scored = [];
    const waiting = [...scored];
    while (waiting.length > 0) {
      const lastShop = ranked.at(-1)?.row.vendor.id;
      const index = waiting.findIndex((p) => p.row.vendor.id !== lastShop);
      ranked.push(...waiting.splice(index === -1 ? 0 : index, 1));
    }

    const page = ranked.slice(offset, offset + limit);
    const liked = input.userId
      ? await this.repos.post.likedIds(
          input.userId,
          page.map((p) => p.row.post.id),
        )
      : new Set<string>();
    return page.map((p) =>
      serializePost(p.row, {
        liked: liked.has(p.row.post.id),
        distanceMeters: p.distance,
      }),
    );
  }

  /** One shop's posts, newest first, for its page. */
  async listForShop(vendorId: string, userId?: string) {
    const rows = (await this.repos.post.listForVendor(vendorId)).slice(0, 20);
    const liked = userId
      ? await this.repos.post.likedIds(
          userId,
          rows.map((row) => row.post.id),
        )
      : new Set<string>();
    return rows.map((row) =>
      serializePost(row, { liked: liked.has(row.post.id) }),
    );
  }

  async listLiked(userId: string) {
    const rows = await this.repos.post.listLiked(userId);
    return rows.map((row) => serializePost(row, { liked: true }));
  }

  async get(postId: string, userId?: string) {
    const row = await this.repos.post.findById(postId);
    if (!row) throw notFound("Post not found");
    const liked = userId
      ? (await this.repos.post.likedIds(userId, [postId])).has(postId)
      : false;
    return serializePost(row, { liked });
  }

  async setLike(userId: string, postId: string, liked: boolean) {
    const likeCount = await this.repos.post.setLike(postId, userId, liked);
    if (likeCount == null) throw notFound("Post not found");
    return { liked, likeCount };
  }
}
