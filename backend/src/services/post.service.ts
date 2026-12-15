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

  /** Newest posts of shops within range (or everywhere if no location). */
  async feed(input: {
    userId?: string;
    lat?: number;
    lng?: number;
    radiusMeters?: number;
    limit?: number;
    before?: string;
  }) {
    const { lat, lng, radiusMeters = 5000 } = input;
    const limit = Math.min(input.limit ?? 20, 50);
    const rows = await this.repos.post.listRecent(
      // Over-fetch: some will be filtered out by distance.
      limit * 4,
      input.before ? new Date(input.before) : undefined,
    );
    const located = rows
      .map((row) => ({
        row,
        distance:
          lat != null && lng != null
            ? haversineDistanceMeters(
                lat,
                lng,
                Number(row.vendor.latitude),
                Number(row.vendor.longitude),
              )
            : null,
      }))
      .filter((p) => p.distance == null || p.distance <= radiusMeters)
      .slice(0, limit);
    const liked = input.userId
      ? await this.repos.post.likedIds(
          input.userId,
          located.map((p) => p.row.post.id),
        )
      : new Set<string>();
    return located.map((p) =>
      serializePost(p.row, {
        liked: liked.has(p.row.post.id),
        distanceMeters: p.distance,
      }),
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
