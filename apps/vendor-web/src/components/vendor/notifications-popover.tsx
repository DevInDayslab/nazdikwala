"use client";

import { useCallback, useEffect, useId, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { Bell } from "lucide-react";

import { formatDate } from "@/components/vendor/ui";
import { useAuth } from "@/features/auth/auth-context";
import { subscribeSse } from "@/lib/sse";
import {
  clearAllNotifications,
  listNotifications,
  markAllNotificationsRead,
  markNotificationRead,
  type InboxNotification,
} from "@/lib/notifications";

function applyReadAt(items: InboxNotification[], readAt: string) {
  return items.map((item) =>
    item.readAt ? item : { ...item, readAt },
  );
}

function isOrderInboxItem(item: InboxNotification) {
  return item.type === "ORDER_UPDATE" || item.data?.type === "new_order";
}

export function NotificationsPopover() {
  const router = useRouter();
  const { vendor } = useAuth();
  const [open, setOpen] = useState(false);
  const [items, setItems] = useState<InboxNotification[]>([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [actionBusy, setActionBusy] = useState(false);
  const panelId = useId();
  const rootRef = useRef<HTMLDivElement>(null);
  const viewedMarkedRef = useRef(false);

  const unreadCount = items.filter((item) => !item.readAt).length;
  const badgeLabel =
    unreadCount > 0
      ? unreadCount > 99
        ? "99+"
        : String(unreadCount)
      : null;

  const refresh = useCallback(async (silent: boolean) => {
    if (!silent) setLoading(true);
    if (!silent) setError(null);
    try {
      const rows = await listNotifications();
      const orderInboxOn = vendor?.orderInboxNotificationsEnabled !== false;
      setItems(
        orderInboxOn ? rows : rows.filter((item) => !isOrderInboxItem(item)),
      );
    } catch (e) {
      if (!silent) {
        const message =
          e && typeof e === "object" && "message" in e
            ? String((e as { message: unknown }).message)
            : "Could not load notifications";
        setError(message);
      }
    } finally {
      if (!silent) setLoading(false);
    }
  }, [vendor?.orderInboxNotificationsEnabled]);

  useEffect(() => {
    void refresh(false);
  }, [refresh]);

  useEffect(() => {
    const unsubVendor = subscribeSse("/vendors/me/events", () => {
      void refresh(true);
    });
    const unsubChats = subscribeSse("/vendors/me/conversations/events", () => {
      void refresh(true);
    });
    return () => {
      unsubVendor();
      unsubChats();
    };
  }, [refresh]);

  useEffect(() => {
    if (!open) return;
    viewedMarkedRef.current = false;
    void refresh(true);
  }, [open, refresh]);

  useEffect(() => {
    if (!open) {
      viewedMarkedRef.current = false;
      return;
    }
    if (loading || viewedMarkedRef.current) return;
    if (!items.some((item) => !item.readAt)) return;

    viewedMarkedRef.current = true;
    const readAt = new Date().toISOString();
    setItems((current) => applyReadAt(current, readAt));
    void markAllNotificationsRead().catch(() => {
      viewedMarkedRef.current = false;
      void refresh(true);
    });
  }, [open, loading, items, refresh]);

  useEffect(() => {
    if (!open) return;
    const onPointer = (event: MouseEvent) => {
      if (!rootRef.current?.contains(event.target as Node)) {
        setOpen(false);
      }
    };
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") setOpen(false);
    };
    document.addEventListener("mousedown", onPointer);
    document.addEventListener("keydown", onKey);
    return () => {
      document.removeEventListener("mousedown", onPointer);
      document.removeEventListener("keydown", onKey);
    };
  }, [open]);

  async function handleItemClick(
    notificationId: string,
    readAt: string | null,
    data?: Record<string, unknown> | null,
  ) {
    const conversationId =
      data?.type === "vendor_message" && typeof data.conversationId === "string"
        ? data.conversationId
        : null;
    if (conversationId) {
      setOpen(false);
      router.push(`/messages/${conversationId}`);
      return;
    }

    const orderId =
      data?.type === "new_order" && typeof data.orderId === "string"
        ? data.orderId
        : typeof data?.orderId === "string"
          ? data.orderId
          : null;
    if (orderId && data?.type === "new_order") {
      setOpen(false);
      router.push(`/orders/${orderId}`);
    }

    if (readAt) return;
    const readTimestamp = new Date().toISOString();
    setItems((current) =>
      current.map((item) =>
        item.id === notificationId ? { ...item, readAt: readTimestamp } : item,
      ),
    );
    try {
      await markNotificationRead(notificationId);
    } catch {
      setItems((current) =>
        current.map((item) =>
          item.id === notificationId ? { ...item, readAt: null } : item,
        ),
      );
    }
  }

  async function handleMarkAllRead() {
    if (unreadCount === 0 || actionBusy) return;
    setActionBusy(true);
    const readAt = new Date().toISOString();
    setItems((current) => applyReadAt(current, readAt));
    try {
      await markAllNotificationsRead();
    } catch {
      void refresh(true);
    } finally {
      setActionBusy(false);
    }
  }

  async function handleClear() {
    if (items.length === 0 || actionBusy) return;
    setActionBusy(true);
    try {
      await clearAllNotifications();
      setItems([]);
      setError(null);
    } catch (e) {
      const message =
        e && typeof e === "object" && "message" in e
          ? String((e as { message: unknown }).message)
          : "Could not clear notifications";
      setError(message);
    } finally {
      setActionBusy(false);
    }
  }

  const showActions = !error && items.length > 0;

  return (
    <div className="notifications-menu" ref={rootRef}>
      <button
        aria-controls={panelId}
        aria-expanded={open}
        aria-haspopup="dialog"
        aria-label={
          unreadCount > 0
            ? `Notifications, ${unreadCount} unread`
            : "Notifications"
        }
        className="page-header-icon-btn"
        onClick={() => setOpen((value) => !value)}
        type="button"
      >
        <Bell aria-hidden size={18} strokeWidth={1.75} />
        {badgeLabel ? (
          <span className="page-header-notify-badge">{badgeLabel}</span>
        ) : null}
      </button>
      {open ? (
        <div
          aria-labelledby={`${panelId}-title`}
          className="notifications-panel"
          id={panelId}
          role="dialog"
        >
          <div className="notifications-panel-header">
            <p className="notifications-panel-title" id={`${panelId}-title`}>
              Notifications
            </p>
          </div>
          <div className="notifications-panel-body">
            {loading && items.length === 0 ? (
              <p className="notifications-muted">Loading…</p>
            ) : null}
            {error ? (
              <p className="notifications-error" role="alert">
                {error}
              </p>
            ) : null}
            {!loading && !error && items.length === 0 ? (
              <div className="notifications-empty">
                <Bell
                  aria-hidden
                  className="notifications-empty-icon"
                  size={28}
                  strokeWidth={1.5}
                />
                <p>No notifications yet</p>
              </div>
            ) : null}
            {items.length > 0 ? (
              <ul className="notifications-list">
                {items.map((item) => (
                  <li key={item.id}>
                    <button
                      className={
                        item.readAt
                          ? "notifications-item"
                          : "notifications-item notifications-item--unread"
                      }
                      onClick={() =>
                        void handleItemClick(item.id, item.readAt, item.data)
                      }
                      type="button"
                    >
                      <span className="notifications-item-title">
                        {item.title}
                      </span>
                      {item.body ? (
                        <span className="notifications-item-body muted">
                          {item.body}
                        </span>
                      ) : null}
                      <time
                        className="notifications-item-time small muted"
                        dateTime={item.createdAt}
                      >
                        {formatDate(item.createdAt)}
                      </time>
                    </button>
                  </li>
                ))}
              </ul>
            ) : null}
          </div>
          {showActions ? (
            <div className="notifications-panel-footer">
              <button
                className="secondary-button notifications-panel-action"
                disabled={actionBusy || unreadCount === 0}
                onClick={() => void handleMarkAllRead()}
                type="button"
              >
                Mark all read
              </button>
              <button
                className="secondary-button notifications-panel-action notifications-panel-action--danger"
                disabled={actionBusy}
                onClick={() => void handleClear()}
                type="button"
              >
                Clear
              </button>
            </div>
          ) : null}
        </div>
      ) : null}
    </div>
  );
}
