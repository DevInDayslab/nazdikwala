import type { FastifyReply, FastifyRequest } from "fastify";

import { getConfig } from "../config/index.js";
import { corsHeadersForOrigin } from "../http/cors-origin.js";

/** Hijacked SSE responses skip @fastify/cors — mirror its allowlist here. */
export function sseCorsHeaders(
  request: FastifyRequest,
  corsOrigins = getConfig().corsOrigins,
): Record<string, string> {
  const origin = request.headers.origin;
  const requestOrigin =
    typeof origin === "string"
      ? origin
      : Array.isArray(origin)
        ? origin[0]
        : undefined;
  return corsHeadersForOrigin(requestOrigin, corsOrigins);
}

export function openSseStream<T extends { type: string }>(
  request: FastifyRequest,
  reply: FastifyReply,
  options: {
    onSubscribe: (send: (event: T) => void) => () => void;
    onConnect?: () => () => void;
  },
) {
  reply.hijack();
  reply.raw.writeHead(200, {
    "Content-Type": "text/event-stream; charset=utf-8",
    "Cache-Control": "no-cache, no-transform",
    Connection: "keep-alive",
    "X-Accel-Buffering": "no",
    ...sseCorsHeaders(request),
  });
  reply.raw.write(": connected\n\n");

  const send = (event: T) => {
    reply.raw.write(`event: ${event.type}\n`);
    reply.raw.write(`data: ${JSON.stringify(event)}\n\n`);
  };

  const unsubscribe = options.onSubscribe(send);
  const disconnectPresence = options.onConnect?.();
  const heartbeat = setInterval(() => {
    reply.raw.write(": ping\n\n");
  }, 15000);

  const cleanup = () => {
    clearInterval(heartbeat);
    unsubscribe();
    disconnectPresence?.();
  };

  request.raw.on("close", cleanup);
  request.raw.on("error", cleanup);
}
