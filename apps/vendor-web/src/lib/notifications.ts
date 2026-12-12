import { apiRequest } from "./api-client";

export type InboxNotification = {
  id: string;
  type: string;
  title: string;
  body: string;
  data?: Record<string, unknown> | null;
  readAt: string | null;
  createdAt: string;
};

export async function listNotifications(limit = 30): Promise<InboxNotification[]> {
  const res = await apiRequest<{ data: InboxNotification[] }>(
    `/notifications?limit=${limit}`,
  );
  return res.data ?? [];
}

export async function markNotificationRead(notificationId: string): Promise<void> {
  await apiRequest(`/notifications/${notificationId}/read`, { method: "POST" });
}

export async function markAllNotificationsRead(): Promise<void> {
  await apiRequest("/notifications/read-all", { method: "POST" });
}

export async function clearAllNotifications(): Promise<void> {
  await apiRequest("/notifications", { method: "DELETE" });
}
