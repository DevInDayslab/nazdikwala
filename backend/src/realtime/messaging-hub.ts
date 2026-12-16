export type ChatMessagePayload = {
  id: string;
  senderRole: string;
  body: string;
  createdAt: string;
  timeLabel: string;
  isRead: boolean;
};

export type ConversationMessageEvent = {
  type: "message.created";
  conversationId: string;
  customerUserId: string;
  vendorId: string;
  message: ChatMessagePayload;
  preview: string;
  lastMessageAt: string;
};

export type ConversationReadEvent = {
  type: "conversation.read";
  conversationId: string;
  customerUserId: string;
  vendorId: string;
  readerRole: "CUSTOMER" | "VENDOR";
  readAt: string;
};

export type PresenceChangedEvent = {
  type: "presence.changed";
  subjectType: "CUSTOMER" | "VENDOR";
  subjectId: string;
  isOnline: boolean;
};

export type MessagingRealtimeEvent =
  | ConversationMessageEvent
  | ConversationReadEvent
  | PresenceChangedEvent;

type Listener = (event: MessagingRealtimeEvent) => void;

/**
 * In-process pub/sub for chat fan-out.
 * Sufficient for a single Fastify process; no Redis required.
 */
class MessagingHub {
  private readonly conversationListeners = new Map<string, Set<Listener>>();
  private readonly customerListeners = new Map<string, Set<Listener>>();
  private readonly vendorListeners = new Map<string, Set<Listener>>();

  publish(event: MessagingRealtimeEvent) {
    if (event.type === "presence.changed") {
      if (event.subjectType === "CUSTOMER") {
        this.emit(this.customerListeners.get(event.subjectId), event);
      } else {
        this.emit(this.vendorListeners.get(event.subjectId), event);
      }
      return;
    }

    this.emit(this.conversationListeners.get(event.conversationId), event);
    this.emit(this.customerListeners.get(event.customerUserId), event);
    this.emit(this.vendorListeners.get(event.vendorId), event);
  }

  /**
   * P2P events are written per viewer, so they go to that user's inbox stream
   * and to their own stream of the thread, never to the shared one.
   */
  publishToUser(userId: string, event: ConversationMessageEvent | ConversationReadEvent) {
    this.emit(this.conversationListeners.get(`${event.conversationId}:${userId}`), event);
    this.emit(this.customerListeners.get(userId), event);
  }

  publishMessage(event: ConversationMessageEvent) {
    this.publish(event);
  }

  publishRead(event: ConversationReadEvent) {
    this.publish(event);
  }

  publishPresence(event: Omit<PresenceChangedEvent, "type">) {
    const payload: PresenceChangedEvent = {
      type: "presence.changed",
      ...event,
    };

    if (event.subjectType === "VENDOR") {
      for (const listeners of this.customerListeners.values()) {
        this.emit(listeners, payload);
      }
      this.emit(this.vendorListeners.get(event.subjectId), payload);
      return;
    }

    for (const listeners of this.vendorListeners.values()) {
      this.emit(listeners, payload);
    }
    this.emit(this.customerListeners.get(event.subjectId), payload);
  }

  subscribeConversation(conversationId: string, listener: Listener) {
    return this.subscribe(this.conversationListeners, conversationId, listener);
  }

  subscribeCustomer(customerUserId: string, listener: Listener) {
    return this.subscribe(this.customerListeners, customerUserId, listener);
  }

  subscribeVendor(vendorId: string, listener: Listener) {
    return this.subscribe(this.vendorListeners, vendorId, listener);
  }

  private subscribe(
    map: Map<string, Set<Listener>>,
    key: string,
    listener: Listener,
  ) {
    const set = map.get(key) ?? new Set<Listener>();
    set.add(listener);
    map.set(key, set);
    return () => {
      const current = map.get(key);
      if (!current) return;
      current.delete(listener);
      if (current.size === 0) {
        map.delete(key);
      }
    };
  }

  private emit(
    listeners: Set<Listener> | undefined,
    event: MessagingRealtimeEvent,
  ) {
    if (!listeners) return;
    for (const listener of listeners) {
      try {
        listener(event);
      } catch {
        // Ignore subscriber errors so one bad client does not break fan-out.
      }
    }
  }
}

export const messagingHub = new MessagingHub();
