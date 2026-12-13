import type { Repositories } from "../repositories/index.js";
import { badRequest, notFound } from "../utils/errors.js";
import { toPublicMediaUrl } from "../utils/media-url.js";
import { REPORTS_TO_HIDE } from "./listing.service.js";

export class SafetyService {
  constructor(private readonly repos: Repositories) {}

  async listBlocked(userId: string) {
    const rows = await this.repos.listing.listBlocked(userId);
    return rows.map((row) => ({
      userId: row.userId,
      name: row.name?.trim() || "Gloxal user",
      imageUrl: toPublicMediaUrl(row.imageUrl),
      blockedAt: row.blockedAt.toISOString(),
    }));
  }

  /** Blocking also tells the moderation team (App Store guideline 1.2). */
  async block(userId: string, targetId: string) {
    if (userId === targetId) throw badRequest("You can't block yourself");
    if (!(await this.repos.user.getById(targetId))) throw notFound("User not found");
    if (await this.repos.listing.block(userId, targetId)) {
      await this.repos.listing.addReport({
        reporterUserId: userId,
        reportedUserId: targetId,
        reason: "harassment",
        details: "Blocked from Buy / Sell.",
      });
    }
    return { blocked: true };
  }

  async unblock(userId: string, targetId: string) {
    await this.repos.listing.unblock(userId, targetId);
    return { blocked: false };
  }

  async report(
    userId: string,
    input: {
      listingId?: string;
      conversationId?: string;
      reason: "fraud" | "fake_listing" | "harassment" | "other";
      details?: string;
    },
  ) {
    let reportedUserId: string | undefined;
    if (input.conversationId) {
      const conversation = await this.repos.messaging.findConversationById(input.conversationId);
      const users = [conversation?.customerUserId, conversation?.peerUserId];
      if (conversation?.type !== "p2p" || !users.includes(userId)) {
        throw notFound("Conversation not found");
      }
      reportedUserId = users.find((id) => id !== userId) ?? undefined;
    }

    const listing = input.listingId
      ? await this.repos.listing.findById(input.listingId)
      : null;
    if (input.listingId && !listing) throw notFound("Listing not found");
    if (listing?.sellerId === userId) throw badRequest("This is your own ad");

    await this.repos.listing.addReport({
      reporterUserId: userId,
      reportedUserId: reportedUserId ?? listing?.sellerId,
      listingId: listing?.id,
      conversationId: input.conversationId,
      reason: input.reason,
      details: input.details,
    });

    if (listing) {
      const count = await this.repos.listing.countOpenReports(listing.id);
      await this.repos.listing.update(listing.id, {
        reportCount: count,
        ...(count >= REPORTS_TO_HIDE && listing.status === "active"
          ? { status: "under_review" as const }
          : {}),
      });
    }
    return { reported: true };
  }
}
