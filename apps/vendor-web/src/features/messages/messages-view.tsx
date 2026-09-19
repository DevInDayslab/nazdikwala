"use client";

import { FormEvent, useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { useParams } from "next/navigation";

import {
  asArray,
  asRecord,
  asString,
  EmptyState,
  ErrorState,
  LoadingState,
  PageHeader,
  Panel,
} from "@/components/vendor/ui";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { resolveMediaUrl } from "@/lib/api-client";
import { uploadImageFile } from "@/lib/media";
import { subscribeSse } from "@/lib/sse";
import {
  getConversation,
  listConversations,
  listMessages,
  markConversationRead,
  sendMessage,
} from "@/lib/vendor-api";

export function MessagesView() {
  const [threads, setThreads] = useState<Array<Record<string, unknown>>>([]);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    try {
      const result = await listConversations();
      setThreads(result.data ?? []);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load();
    return subscribeSse("/vendors/me/conversations/events", () => {
      void load();
    });
  }, [load]);

  if (loading) return <LoadingState />;

  return (
    <>
      <PageHeader title="Messages" description="Customer chats with live updates." />
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        {threads.length === 0 ? (
          <EmptyState label="No conversations yet." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Customer</th>
                  <th>Preview</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {threads.map((thread) => (
                  <tr key={asString(thread.id)}>
                    <td>{asString(thread.customerName, "Customer")}</td>
                    <td>{asString(thread.lastMessagePreview)}</td>
                    <td>
                      <Link className="detail-link" href={`/messages/${asString(thread.id)}`}>
                        Open
                      </Link>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Panel>
    </>
  );
}

export function ConversationView() {
  const params = useParams<{ id: string }>();
  const conversationId = params.id;
  const [detail, setDetail] = useState<Record<string, unknown> | null>(null);
  const [messages, setMessages] = useState<Array<Record<string, unknown>>>([]);
  const [text, setText] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    try {
      const [nextDetail, nextMessages] = await Promise.all([
        getConversation(conversationId),
        listMessages(conversationId),
      ]);
      setDetail(nextDetail);
      setMessages(nextMessages.data ?? []);
      await markConversationRead(conversationId);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, [conversationId]);

  useEffect(() => {
    void load();
    return subscribeSse(`/vendors/me/conversations/${conversationId}/events`, () => {
      void load();
    });
  }, [conversationId, load]);

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    if (!text.trim()) return;
    try {
      await sendMessage(conversationId, text);
      setText("");
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  async function attachImage(file: File) {
    try {
      const uploaded = await uploadImageFile(file, "chat_image");
      await sendMessage(conversationId, "", uploaded.assetId);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  if (loading) return <LoadingState />;

  return (
    <>
      <PageHeader
        title={asString(detail?.customerName, "Conversation")}
        description={
          detail?.orderNumber ? `Order ${asString(detail.orderNumber)}` : "Customer chat"
        }
      />
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        <div className="chat-log">
          {asArray(messages).map((item) => {
            const row = asRecord(item);
            if (!row) return null;
            const mine = asString(row.senderRole) === "VENDOR";
            const mediaUrl = resolveMediaUrl(asString(row.mediaUrl) || null);
            return (
              <div className={mine ? "chat-bubble mine" : "chat-bubble"} key={asString(row.id)}>
                <p>{asString(row.body)}</p>
                {mediaUrl ? (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img alt="" src={mediaUrl} style={{ maxWidth: 180, marginTop: 8 }} />
                ) : null}
                <p className="muted small">{asString(row.timeLabel)}</p>
              </div>
            );
          })}
        </div>
        <form className="filters-row" onSubmit={onSubmit}>
          <input
            onChange={(event) => setText(event.target.value)}
            placeholder="Message"
            value={text}
          />
          <input
            accept="image/*"
            onChange={(event) => {
              const file = event.target.files?.[0];
              if (file) void attachImage(file);
            }}
            type="file"
          />
          <button className="primary-button small" type="submit">
            Send
          </button>
        </form>
      </Panel>
    </>
  );
}
