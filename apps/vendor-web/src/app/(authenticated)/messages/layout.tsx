"use client";

import { usePathname } from "next/navigation";

import { MessagesShell } from "@/features/messages/messages-view";

function conversationIdFromPath(pathname: string | null): string | null {
  if (!pathname?.startsWith("/messages/")) return null;
  const segment = pathname.slice("/messages/".length).split("/")[0]?.trim();
  return segment || null;
}

export default function MessagesLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const pathname = usePathname();
  const selectedId = conversationIdFromPath(pathname);

  return (
    <>
      <MessagesShell selectedConversationId={selectedId} />
      {children}
    </>
  );
}
