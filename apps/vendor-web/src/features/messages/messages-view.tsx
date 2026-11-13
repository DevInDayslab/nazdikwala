"use client";

import {
  Fragment,
  FormEvent,
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
} from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import {
  ArrowLeft,
  Check,
  CheckCheck,
  MessageCircleMore,
  Paperclip,
  Search,
  Send,
} from "lucide-react";

import { asArray, asRecord, asString, ErrorState } from "@/components/vendor/ui";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { resolveMediaUrl } from "@/lib/api-client";
import { uploadImageFile } from "@/lib/media";
import {
  CHAT_TIME_ZONE,
  dayDividerLabel,
  parseChatTimestamp,
  shouldShowChatDayDivider,
} from "@/lib/messages-formatters";
import { subscribeSse } from "@/lib/sse";
import {
  getConversation,
  listConversations,
  listMessages,
  markConversationRead,
  sendMessage,
} from "@/lib/vendor-api";

type ThreadRow = Record<string, unknown>;

function formatMessageTimeIst(
  createdAt: string | null | undefined,
  fallback: string,
): string {
  const iso = createdAt?.trim();
  if (!iso) return fallback;
  const instant = new Date(iso);
  if (Number.isNaN(instant.getTime())) return fallback;
  return new Intl.DateTimeFormat("en-IN", {
    timeZone: CHAT_TIME_ZONE,
    hour: "numeric",
    minute: "2-digit",
    hour12: true,
  }).format(instant);
}

function OutgoingMessageReceipt({ isRead }: { isRead: boolean }) {
  return (
    <span
      aria-label={isRead ? "Seen" : "Delivered"}
      className={isRead ? "wa-bubble__ticks is-read" : "wa-bubble__ticks"}
    >
      {isRead ? (
        <CheckCheck size={14} strokeWidth={2} />
      ) : (
        <Check size={14} strokeWidth={2} />
      )}
    </span>
  );
}


function ThreadAvatar({
  imageUrl,
  initials,
  name,
}: {
  imageUrl: string | null;
  initials: string;
  name: string;
}) {
  const resolved = resolveMediaUrl(imageUrl);
  if (resolved) {
    return (
      // eslint-disable-next-line @next/next/no-img-element
      <img alt="" className="wa-avatar" src={resolved} />
    );
  }

  return (
    <span aria-hidden className="wa-avatar wa-avatar--initials">
      {initials || name.slice(0, 2).toUpperCase() || "?"}
    </span>
  );
}

function WaThreadListSkeleton() {
  return (
    <ul className="wa-thread-list" role="list">
      {Array.from({ length: 6 }, (_, index) => (
        <li key={index}>
          <div className="wa-thread wa-thread--skeleton" aria-hidden>
            <span className="wa-skeleton wa-skeleton--avatar" />
            <div className="wa-thread__body">
              <div className="wa-thread__top">
                <span className="wa-skeleton wa-skeleton--line-md" />
                <span className="wa-skeleton wa-skeleton--line-xs" />
              </div>
              <span className="wa-skeleton wa-skeleton--line-lg" />
            </div>
          </div>
        </li>
      ))}
    </ul>
  );
}

function WaChatLogSkeleton() {
  return (
    <div className="wa-chat__log-skeleton" aria-busy="true" role="status">
      <span className="wa-skeleton wa-bubble-skeleton wa-bubble-skeleton--in" />
      <span className="wa-skeleton wa-bubble-skeleton wa-bubble-skeleton--in short" />
      <span className="wa-skeleton wa-bubble-skeleton wa-bubble-skeleton--out" />
      <span className="wa-skeleton wa-bubble-skeleton wa-bubble-skeleton--out short" />
    </div>
  );
}

export function MessagesShell({
  selectedConversationId,
}: {
  selectedConversationId: string | null;
}) {
  const router = useRouter();
  const [threads, setThreads] = useState<ThreadRow[]>([]);
  const [detail, setDetail] = useState<Record<string, unknown> | null>(null);
  const [messages, setMessages] = useState<Array<Record<string, unknown>>>([]);
  const [text, setText] = useState("");
  const [query, setQuery] = useState("");
  const [listError, setListError] = useState<string | null>(null);
  const [chatError, setChatError] = useState<string | null>(null);
  const [listLoading, setListLoading] = useState(true);
  const [chatLoading, setChatLoading] = useState(false);
  const fileInputRef = useRef<HTMLInputElement>(null);
  const chatLogRef = useRef<HTMLDivElement>(null);
  const chatLoadGeneration = useRef(0);
  const ackedLocalIds = useRef(new Set<string>());

  const loadThreads = useCallback(async () => {
    try {
      const result = await listConversations();
      setThreads(result.data ?? []);
      setListError(null);
    } catch (err) {
      setListError(getApiErrorMessage(err));
    } finally {
      setListLoading(false);
    }
  }, []);

  const loadConversation = useCallback(
    async (
      conversationId: string,
      options?: { silent?: boolean; dropLocalIds?: string[] },
    ) => {
      const generation = ++chatLoadGeneration.current;
      if (!options?.silent) {
        setChatLoading(true);
        setMessages([]);
        setDetail(null);
      }

      try {
        const [nextDetail, nextMessages] = await Promise.all([
          getConversation(conversationId),
          listMessages(conversationId),
        ]);
        if (generation !== chatLoadGeneration.current) return;

        const serverMessages = nextMessages.data ?? [];
        const dropLocalIds = new Set(options?.dropLocalIds ?? []);
        setDetail(nextDetail);
        setMessages((current) => {
          const pending = current.filter((row) => {
            const id = asString(row.id);
            return (
              id.startsWith("local-") &&
              !dropLocalIds.has(id) &&
              !ackedLocalIds.current.has(id)
            );
          });
          return pending.length === 0 ? serverMessages : [...serverMessages, ...pending];
        });
        setChatError(null);
        await markConversationRead(conversationId);
        void loadThreads();
      } catch (err) {
        if (generation !== chatLoadGeneration.current) return;
        setChatError(getApiErrorMessage(err));
      } finally {
        if (generation === chatLoadGeneration.current) {
          setChatLoading(false);
        }
      }
    },
    [loadThreads],
  );

  useEffect(() => {
    void loadThreads();
    return subscribeSse("/vendors/me/conversations/events", () => {
      void loadThreads();
      if (selectedConversationId) {
        void loadConversation(selectedConversationId, { silent: true });
      }
    });
  }, [loadConversation, loadThreads, selectedConversationId]);

  useEffect(() => {
    if (!selectedConversationId) {
      chatLoadGeneration.current += 1;
      setDetail(null);
      setMessages([]);
      setChatLoading(false);
      setChatError(null);
      return;
    }

    void loadConversation(selectedConversationId);
    return subscribeSse(
      `/vendors/me/conversations/${selectedConversationId}/events`,
      () => {
        void loadConversation(selectedConversationId, { silent: true });
      },
    );
  }, [loadConversation, selectedConversationId]);

  useEffect(() => {
    if (chatLoading) return;
    const node = chatLogRef.current;
    if (!node) return;
    node.scrollTop = node.scrollHeight;
  }, [chatLoading, messages, selectedConversationId]);

  const filteredThreads = useMemo(() => {
    const needle = query.trim().toLowerCase();
    if (!needle) return threads;
    return threads.filter((thread) => {
      const name = asString(thread.customerName, "Customer").toLowerCase();
      const preview = asString(thread.lastMessagePreview).toLowerCase();
      return name.includes(needle) || preview.includes(needle);
    });
  }, [query, threads]);

  const selectedThread = useMemo(() => {
    if (!selectedConversationId) return null;
    return (
      threads.find(
        (thread) => asString(thread.id) === selectedConversationId,
      ) ?? null
    );
  }, [selectedConversationId, threads]);

  const headerName = asString(
    detail?.customerName ?? selectedThread?.customerName,
    "Customer",
  );
  const headerInitials = asString(
    detail?.customerInitials ?? selectedThread?.customerInitials,
    "C",
  );
  const headerImage =
    asString(detail?.customerImageUrl ?? selectedThread?.customerImageUrl) ||
    null;
  const headerSubtitle = detail?.peerIsOnline
    ? "Online"
    : detail?.orderNumber
      ? `Order ${asString(detail.orderNumber)}`
      : selectedThread?.orderNumber
        ? `Order ${asString(selectedThread.orderNumber)}`
        : chatLoading && !detail
          ? "Loading…"
          : "Customer chat";

  function onSubmit(event: FormEvent) {
    event.preventDefault();
    const body = text.trim();
    if (!selectedConversationId || !body) return;
    const conversationId = selectedConversationId;
    const tempId = `local-${Date.now().toString(36)}`;
    setText("");
    setChatError(null);
    setMessages((current) => [
      ...current,
      {
        id: tempId,
        body,
        senderRole: "VENDOR",
        createdAt: new Date().toISOString(),
        isRead: false,
      },
    ]);
    setThreads((current) =>
      current.map((thread) =>
        asString(thread.id) === conversationId
          ? { ...thread, lastMessagePreview: body }
          : thread,
      ),
    );
    void sendMessage(conversationId, body)
      .then(() => {
        ackedLocalIds.current.add(tempId);
        return loadConversation(conversationId, { silent: true, dropLocalIds: [tempId] });
      })
      .catch((err: unknown) => {
        setMessages((current) => current.filter((row) => asString(row.id) !== tempId));
        setText(body);
        setChatError(getApiErrorMessage(err));
      });
  }

  function attachImage(file: File) {
    if (!selectedConversationId) return;
    const conversationId = selectedConversationId;
    const tempId = `local-${Date.now().toString(36)}`;
    const preview = URL.createObjectURL(file);
    setChatError(null);
    setMessages((current) => [
      ...current,
      {
        id: tempId,
        body: "",
        senderRole: "VENDOR",
        mediaUrl: preview,
        createdAt: new Date().toISOString(),
        isRead: false,
      },
    ]);
    void uploadImageFile(file, "chat_image")
      .then((uploaded) => sendMessage(conversationId, "", uploaded.assetId))
      .then(() => {
        ackedLocalIds.current.add(tempId);
        return loadConversation(conversationId, { silent: true, dropLocalIds: [tempId] });
      })
      .catch((err: unknown) => {
        URL.revokeObjectURL(preview);
        setMessages((current) => current.filter((row) => asString(row.id) !== tempId));
        setChatError(getApiErrorMessage(err));
      });
  }

  const showChatLogSkeleton = Boolean(
    selectedConversationId && chatLoading && messages.length === 0,
  );

  return (
    <div
      className={
        selectedConversationId
          ? "wa-messages wa-messages--chat-open"
          : "wa-messages"
      }
    >
      <aside aria-label="Conversations" className="wa-messages-list">
        <header className="wa-messages-list__head">
          <h1 className="wa-messages-list__title">Chats</h1>
        </header>
        <label className="wa-search">
          <Search aria-hidden size={18} strokeWidth={1.75} />
          <input
            onChange={(event) => setQuery(event.target.value)}
            placeholder="Search or start a new chat"
            type="search"
            value={query}
          />
        </label>
        {listError ? <ErrorState message={listError} /> : null}
        {listLoading ? (
          <WaThreadListSkeleton />
        ) : (
          <ul className="wa-thread-list" role="list">
            {filteredThreads.length === 0 ? (
              <li className="wa-thread-list__empty">
                <p className="wa-empty-copy">No conversations yet.</p>
              </li>
            ) : (
              filteredThreads.map((thread) => {
                const id = asString(thread.id);
                const active = id === selectedConversationId;
                const unread = Number(thread.unreadCount ?? 0) > 0;
                return (
                  <li key={id}>
                    <Link
                      className={active ? "wa-thread is-active" : "wa-thread"}
                      href={`/messages/${id}`}
                      scroll={false}
                    >
                      <ThreadAvatar
                        imageUrl={asString(thread.customerImageUrl) || null}
                        initials={asString(thread.customerInitials, "C")}
                        name={asString(thread.customerName, "Customer")}
                      />
                      <div className="wa-thread__body">
                        <div className="wa-thread__top">
                          <span className="wa-thread__name">
                            {asString(thread.customerName, "Customer")}
                          </span>
                          <span className="wa-thread__time">
                            {asString(thread.timeLabel)}
                          </span>
                        </div>
                        <div className="wa-thread__bottom">
                          <span className="wa-thread__preview">
                            {asString(thread.lastMessagePreview)}
                          </span>
                          {unread ? (
                            <span className="wa-thread__badge">
                              {Number(thread.unreadCount)}
                            </span>
                          ) : null}
                        </div>
                      </div>
                    </Link>
                  </li>
                );
              })
            )}
          </ul>
        )}
      </aside>

      <section aria-label="Conversation" className="wa-chat">
        {!selectedConversationId ? (
          <div className="wa-chat-empty">
            <MessageCircleMore aria-hidden size={120} strokeWidth={1} />
            <p>Customer messages</p>
            <span>
              Select a chat from the list to continue the conversation.
            </span>
          </div>
        ) : (
          <>
            <header className="wa-chat__head">
              <button
                className="wa-chat__back"
                onClick={() => router.push("/messages", { scroll: false })}
                type="button"
              >
                <ArrowLeft aria-hidden size={22} strokeWidth={1.75} />
                <span className="sr-only">Back to chats</span>
              </button>
              <ThreadAvatar
                imageUrl={headerImage}
                initials={headerInitials}
                name={headerName}
              />
              <div className="wa-chat__meta">
                <strong>{headerName}</strong>
                <span>{headerSubtitle}</span>
              </div>
            </header>

            {chatError ? <ErrorState message={chatError} /> : null}

            {showChatLogSkeleton ? (
              <WaChatLogSkeleton />
            ) : (
              <div className="wa-chat__log" ref={chatLogRef}>
                {asArray(messages).map((item, index) => {
                  const row = asRecord(item);
                  if (!row) return null;
                  const mine = asString(row.senderRole) === "VENDOR";
                  const mediaUrl = resolveMediaUrl(asString(row.mediaUrl) || null);
                  const isRead = row.isRead === true;
                  const createdAt = parseChatTimestamp(asString(row.createdAt));
                  const showDayDivider = shouldShowChatDayDivider(messages, index);
                  return (
                    <Fragment key={asString(row.id)}>
                      {showDayDivider && createdAt ? (
                        <div className="wa-day-divider" role="separator">
                          <span>{dayDividerLabel(createdAt)}</span>
                        </div>
                      ) : null}
                      <div
                        className={
                          mine
                            ? "wa-bubble wa-bubble--out"
                            : "wa-bubble wa-bubble--in"
                        }
                      >
                      <div className="wa-bubble__tail">
                        {asString(row.body) ? (
                          <span className="wa-bubble__content">
                            {asString(row.body)}
                          </span>
                        ) : null}
                        <footer className="wa-bubble__meta">
                          <time>
                            {formatMessageTimeIst(
                              asString(row.createdAt),
                              asString(row.timeLabel),
                            )}
                          </time>
                          {mine ? (
                            <OutgoingMessageReceipt isRead={isRead} />
                          ) : null}
                        </footer>
                      </div>
                      {mediaUrl ? (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img
                          alt=""
                          className="wa-bubble__image"
                          src={mediaUrl}
                        />
                      ) : null}
                      </div>
                    </Fragment>
                  );
                })}
              </div>
            )}

            <form className="wa-composer" onSubmit={onSubmit}>
              <button
                aria-label="Attach image"
                className="wa-icon-btn"
                onClick={() => fileInputRef.current?.click()}
                type="button"
              >
                <Paperclip size={22} strokeWidth={1.75} />
              </button>
              <input
                accept="image/*"
                className="sr-only"
                onChange={(event) => {
                  const file = event.target.files?.[0];
                  event.target.value = "";
                  if (file) void attachImage(file);
                }}
                ref={fileInputRef}
                type="file"
              />
              <input
                className="wa-composer__input"
                onChange={(event) => setText(event.target.value)}
                placeholder="Type a message"
                value={text}
              />
              <button
                aria-label="Send message"
                className="wa-composer__send"
                disabled={!text.trim()}
                type="submit"
              >
                <Send size={20} strokeWidth={1.75} />
              </button>
            </form>
          </>
        )}
      </section>
    </div>
  );
}
