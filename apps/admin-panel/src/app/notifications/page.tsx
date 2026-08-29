"use client";

import { useCallback, useMemo, useState } from "react";

import {
  DataTable,
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  StatCard,
  uiStyles,
} from "@/components/ui";
import type { NotificationStats } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { formatDate, useListPage } from "@/lib/hooks";

const notificationTypes = [
  "SYSTEM",
  "PROMOTION",
  "ORDER_UPDATE",
  "BOOKING",
  "JOB",
  "RESTOCK",
] as const;

const targets = [
  { id: "ALL_CUSTOMERS", label: "All customers" },
  { id: "ALL_VENDORS", label: "All vendors" },
  { id: "SELECTED_USERS", label: "Selected users" },
] as const;

export default function NotificationsPage() {
  const { api } = useAuth();
  const [stats, setStats] = useState<NotificationStats | null>(null);
  const [title, setTitle] = useState("");
  const [body, setBody] = useState("");
  const [type, setType] =
    useState<(typeof notificationTypes)[number]>("SYSTEM");
  const [target, setTarget] =
    useState<(typeof targets)[number]["id"]>("ALL_CUSTOMERS");
  const [userIdsText, setUserIdsText] = useState("");
  const [payloadJson, setPayloadJson] = useState("{}");
  const [sending, setSending] = useState(false);
  const [sendError, setSendError] = useState<string | null>(null);

  const fetcher = useCallback(
    async (params: { limit: number; offset: number; query: string; status: string }) => {
      const [statsResult, campaignsResult] = await Promise.all([
        api.getNotificationStats(),
        api.listNotificationCampaigns({
          limit: params.limit,
          offset: params.offset,
          query: params.query || undefined,
          status: params.status || undefined,
        }),
      ]);
      setStats(statsResult);
      return campaignsResult;
    },
    [api],
  );
  const page = useListPage(fetcher);

  const parsedPayload = useMemo(() => {
    try {
      return JSON.parse(payloadJson) as Record<string, unknown>;
    } catch {
      return null;
    }
  }, [payloadJson]);

  const selectedUserIds = useMemo(
    () =>
      userIdsText
        .split(/[\s,]+/)
        .map((value) => value.trim())
        .filter(Boolean),
    [userIdsText],
  );

  async function sendNotification() {
    if (!parsedPayload) {
      setSendError("Payload must be valid JSON");
      return;
    }
    setSending(true);
    setSendError(null);
    try {
      await api.sendNotification({
        title,
        body,
        type,
        target,
        userIds: target === "SELECTED_USERS" ? selectedUserIds : undefined,
        payload: parsedPayload,
        idempotencyKey: `admin-${Date.now()}`,
      });
      setTitle("");
      setBody("");
      await page.reload();
    } catch (error) {
      setSendError(error instanceof Error ? error.message : "Send failed");
    } finally {
      setSending(false);
    }
  }

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Notifications"
        description="FCM broadcast campaigns and delivery history."
      />
      {stats ? (
        <div className={uiStyles.statsGrid}>
          <StatCard label="Campaigns" value={stats.totalCampaigns} />
          <StatCard label="Recipients" value={stats.totalRecipients} />
          <StatCard label="Sent" value={stats.totalSent} />
          <StatCard label="Failed" value={stats.totalFailed} />
        </div>
      ) : page.loading ? (
        <LoadingBlock />
      ) : null}

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Create notification</strong>
        </div>
        <div className={uiStyles.formGrid}>
          <input
            className={uiStyles.input}
            placeholder="Title"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
          />
          <textarea
            className={uiStyles.input}
            placeholder="Message"
            rows={4}
            value={body}
            onChange={(e) => setBody(e.target.value)}
          />
          <label>
            Type
            <select
              className={uiStyles.select}
              value={type}
              onChange={(e) =>
                setType(e.target.value as (typeof notificationTypes)[number])
              }
            >
              {notificationTypes.map((option) => (
                <option key={option} value={option}>
                  {option}
                </option>
              ))}
            </select>
          </label>
          <label>
            Target
            <select
              className={uiStyles.select}
              value={target}
              onChange={(e) =>
                setTarget(e.target.value as (typeof targets)[number]["id"])
              }
            >
              {targets.map((option) => (
                <option key={option.id} value={option.id}>
                  {option.label}
                </option>
              ))}
            </select>
          </label>
          {target === "SELECTED_USERS" ? (
            <textarea
              className={uiStyles.input}
              placeholder="User UUIDs"
              rows={3}
              value={userIdsText}
              onChange={(e) => setUserIdsText(e.target.value)}
            />
          ) : null}
          <label>
            Payload JSON
            <textarea
              className={uiStyles.input}
              rows={4}
              value={payloadJson}
              onChange={(e) => setPayloadJson(e.target.value)}
            />
          </label>
        </div>
        {sendError ? <ErrorBlock message={sendError} /> : null}
        <div className={uiStyles.formActions}>
          <button
            type="button"
            className={uiStyles.btnPrimary}
            disabled={!title.trim() || !body.trim() || !parsedPayload || sending}
            onClick={() => void sendNotification()}
          >
            {sending ? "Sending…" : "Send notification"}
          </button>
        </div>
      </section>

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <input
            className={uiStyles.input}
            placeholder="Search campaigns"
            value={page.query}
            onChange={(e) => page.setQuery(e.target.value)}
          />
          <select
            className={uiStyles.select}
            value={page.status}
            onChange={(e) => page.setStatus(e.target.value)}
          >
            <option value="">All statuses</option>
            <option value="COMPLETED">Completed</option>
            <option value="FAILED">Failed</option>
            <option value="PENDING">Pending</option>
          </select>
        </div>
        {page.loading ? <LoadingBlock /> : null}
        {page.error ? <ErrorBlock message={page.error} /> : null}
        {!page.loading && !page.error ? (
          <DataTable
            rowKey={(row) => String(row.id)}
            rows={page.rows as Array<Record<string, unknown>>}
            columns={[
              { key: "title", header: "Title" },
              { key: "targetType", header: "Target" },
              { key: "status", header: "Status" },
              { key: "recipientCount", header: "Recipients" },
              { key: "sentCount", header: "Sent" },
              { key: "failedCount", header: "Failed" },
              {
                key: "createdAt",
                header: "Created",
                render: (row) => formatDate(String(row.createdAt)),
              },
            ]}
          />
        ) : null}
      </section>
    </div>
  );
}
