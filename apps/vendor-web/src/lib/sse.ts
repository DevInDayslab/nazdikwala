import { getApiBase } from "./api-client";
import { getStoredAccessToken } from "./auth-storage";

export type SseEventHandler = (event: Record<string, unknown>) => void;

type SseStatusHandler = (connected: boolean) => void;

type SseChannel = {
  eventListeners: Set<SseEventHandler>;
  statusListeners: Set<SseStatusHandler>;
  disposeConnection: (() => void) | null;
};

const channels = new Map<string, SseChannel>();

function getChannel(path: string): SseChannel {
  let channel = channels.get(path);
  if (!channel) {
    channel = {
      eventListeners: new Set(),
      statusListeners: new Set(),
      disposeConnection: null,
    };
    channels.set(path, channel);
  }
  return channel;
}

function ensureChannelConnection(path: string, channel: SseChannel) {
  if (channel.disposeConnection) return;
  channel.disposeConnection = openSseConnection(
    path,
    (event) => {
      for (const listener of channel.eventListeners) {
        listener(event);
      }
    },
    (connected) => {
      for (const listener of channel.statusListeners) {
        listener(connected);
      }
    },
  );
}

function maybeTeardownChannel(path: string, channel: SseChannel) {
  if (channel.eventListeners.size > 0 || channel.statusListeners.size > 0) {
    return;
  }
  channel.disposeConnection?.();
  channel.disposeConnection = null;
  channels.delete(path);
}

/** One HTTP stream per path; multiple UI subscribers share it (avoids dev connection starvation). */
export function subscribeSse(
  path: string,
  onEvent: SseEventHandler,
  onStatus?: SseStatusHandler,
) {
  const channel = getChannel(path);
  channel.eventListeners.add(onEvent);
  if (onStatus) channel.statusListeners.add(onStatus);
  ensureChannelConnection(path, channel);

  return () => {
    channel.eventListeners.delete(onEvent);
    if (onStatus) channel.statusListeners.delete(onStatus);
    maybeTeardownChannel(path, channel);
  };
}

function openSseConnection(
  path: string,
  onEvent: SseEventHandler,
  onStatus?: SseStatusHandler,
) {
  let disposed = false;
  let abort: AbortController | null = null;
  let reconnectTimer: ReturnType<typeof setTimeout> | null = null;

  async function open() {
    if (disposed) return;
    abort?.abort();
    abort = new AbortController();
    const token = getStoredAccessToken();
    if (!token) {
      scheduleReconnect();
      return;
    }

    try {
      const response = await fetch(`${getApiBase()}${path}`, {
        headers: {
          Accept: "text/event-stream",
          Authorization: `Bearer ${token}`,
          "Cache-Control": "no-cache",
        },
        signal: abort.signal,
      });
      if (!response.ok || !response.body) {
        scheduleReconnect();
        return;
      }
      onStatus?.(true);

      const reader = response.body.getReader();
      const decoder = new TextDecoder();
      let buffer = "";
      let dataLines: string[] = [];

      while (!disposed) {
        const { done, value } = await reader.read();
        if (done) break;
        buffer += decoder.decode(value, { stream: true });
        const lines = buffer.split(/\r?\n/);
        buffer = lines.pop() ?? "";
        for (const line of lines) {
          if (line === "") {
            if (dataLines.length > 0) {
              try {
                const parsed = JSON.parse(dataLines.join("\n")) as unknown;
                if (parsed && typeof parsed === "object") {
                  onEvent(parsed as Record<string, unknown>);
                }
              } catch {
                // Ignore malformed payloads.
              }
              dataLines = [];
            }
            continue;
          }
          if (line.startsWith(":") || line.startsWith("event:")) continue;
          if (line.startsWith("data:")) {
            dataLines.push(line.slice(5).trimStart());
          }
        }
      }
      scheduleReconnect();
    } catch {
      if (!disposed) scheduleReconnect();
    }
  }

  function scheduleReconnect() {
    onStatus?.(false);
    if (disposed) return;
    if (reconnectTimer) return;
    reconnectTimer = setTimeout(() => {
      reconnectTimer = null;
      void open();
    }, 2000);
  }

  void open();

  return () => {
    disposed = true;
    abort?.abort();
    if (reconnectTimer) clearTimeout(reconnectTimer);
  };
}
