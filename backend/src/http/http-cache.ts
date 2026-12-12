import { createHash } from "node:crypto";
import { promisify } from "node:util";
import { gzip } from "node:zlib";
import type { FastifyInstance } from "fastify";

const gzipAsync = promisify(gzip);
/** Below this a gzip header costs about as much as it saves. */
const MIN_GZIP_BYTES = 1024;

/**
 * For slow networks: every JSON GET gets an ETag (an unchanged response is an
 * empty 304) and larger bodies are gzipped.
 */
export function registerHttpCache(app: FastifyInstance) {
  app.addHook("onSend", async (request, reply, payload) => {
    if (
      request.method !== "GET" ||
      reply.statusCode !== 200 ||
      typeof payload !== "string" ||
      !String(reply.getHeader("content-type")).startsWith("application/json")
    ) {
      return payload;
    }

    const etag = `W/"${createHash("sha1").update(payload).digest("base64url")}"`;
    reply.header("etag", etag);
    // The category list is the same for everyone, so a shared cache may keep it.
    const shared =
      !request.headers.authorization &&
      request.url.startsWith("/v1/categories");
    reply.header("cache-control", shared ? "public, max-age=60" : "private, no-cache");
    reply.header("vary", "Accept-Encoding, Authorization");

    if (request.headers["if-none-match"] === etag) {
      reply.code(304);
      return null;
    }

    if (
      payload.length < MIN_GZIP_BYTES ||
      !/\bgzip\b/.test(String(request.headers["accept-encoding"] ?? ""))
    ) {
      return payload;
    }

    const compressed = await gzipAsync(payload);
    reply.header("content-encoding", "gzip");
    reply.header("content-length", compressed.length);
    return compressed;
  });
}
