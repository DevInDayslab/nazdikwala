import type { FastifyReply, FastifyRequest } from "fastify";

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
