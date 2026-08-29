import { SignJWT, importPKCS8 } from "jose";

import type { Env } from "../config/env.js";

export type FcmSendResult = {
  sent: number;
  failed: number;
  invalidTokens: string[];
};

type TokenSendOutcome = {
  ok: boolean;
  invalid: boolean;
};

export class FcmService {
  private accessTokenCache: { token: string; expiresAt: number } | null = null;

  constructor(private readonly config: Env) {}

  isConfigured() {
    return Boolean(
      this.config.fcm.projectId &&
        this.config.fcm.clientEmail &&
        this.config.fcm.privateKey,
    );
  }

  private normalizedPrivateKey() {
    return this.config.fcm.privateKey.replace(/\\n/g, "\n");
  }

  private async getAccessToken() {
    if (
      this.accessTokenCache &&
      this.accessTokenCache.expiresAt > Date.now() + 60_000
    ) {
      return this.accessTokenCache.token;
    }

    const now = Math.floor(Date.now() / 1000);
    const key = await importPKCS8(this.normalizedPrivateKey(), "RS256");
    const jwt = await new SignJWT({
      scope: "https://www.googleapis.com/auth/firebase.messaging",
    })
      .setProtectedHeader({ alg: "RS256", typ: "JWT" })
      .setIssuer(this.config.fcm.clientEmail)
      .setSubject(this.config.fcm.clientEmail)
      .setAudience("https://oauth2.googleapis.com/token")
      .setIssuedAt(now)
      .setExpirationTime(now + 3600)
      .sign(key);

    const response = await fetch("https://oauth2.googleapis.com/token", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({
        grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
        assertion: jwt,
      }),
    });

    const body = (await response.json()) as {
      access_token?: string;
      expires_in?: number;
      error?: string;
    };

    if (!response.ok || !body.access_token) {
      throw new Error(body.error ?? "Failed to obtain FCM access token");
    }

    this.accessTokenCache = {
      token: body.access_token,
      expiresAt: Date.now() + (body.expires_in ?? 3600) * 1000,
    };
    return body.access_token;
  }

  private isInvalidTokenError(payload: unknown) {
    if (!payload || typeof payload !== "object") return false;
    const error = (payload as { error?: { details?: unknown[]; status?: string } })
      .error;
    if (!error) return false;

    if (error.status === "NOT_FOUND") {
      return true;
    }

    const details = error.details;
    if (!Array.isArray(details)) return false;

    return details.some((detail) => {
      if (!detail || typeof detail !== "object") return false;
      const errorCode = (detail as { errorCode?: string }).errorCode;
      return (
        errorCode === "UNREGISTERED" ||
        errorCode === "INVALID_ARGUMENT" ||
        errorCode === "SENDER_ID_MISMATCH"
      );
    });
  }

  private async sendSingleToken(input: {
    accessToken: string;
    token: string;
    title: string;
    body: string;
    data?: Record<string, string>;
  }): Promise<TokenSendOutcome> {
    const response = await fetch(
      `https://fcm.googleapis.com/v1/projects/${this.config.fcm.projectId}/messages:send`,
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${input.accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token: input.token,
            notification: {
              title: input.title,
              body: input.body,
            },
            data: input.data,
            android: {
              priority: "HIGH",
              notification: {
                channel_id: "nazdikwala_default",
              },
            },
            apns: {
              payload: {
                aps: {
                  sound: "default",
                },
              },
            },
          },
        }),
      },
    );

    if (response.ok) {
      return { ok: true, invalid: false };
    }

    let payload: unknown = null;
    try {
      payload = await response.json();
    } catch {
      payload = null;
    }

    return {
      ok: false,
      invalid: this.isInvalidTokenError(payload),
    };
  }

  async sendToTokens(input: {
    tokens: string[];
    title: string;
    body: string;
    data?: Record<string, string>;
  }): Promise<FcmSendResult> {
    if (!this.isConfigured() || input.tokens.length === 0) {
      return { sent: 0, failed: input.tokens.length, invalidTokens: [] };
    }

    const accessToken = await this.getAccessToken();
    let sent = 0;
    let failed = 0;
    const invalidTokens: string[] = [];

    for (const token of input.tokens) {
      const outcome = await this.sendSingleToken({
        accessToken,
        token,
        title: input.title,
        body: input.body,
        data: input.data,
      });

      if (outcome.ok) {
        sent += 1;
      } else {
        failed += 1;
        if (outcome.invalid) {
          invalidTokens.push(token);
        }
      }
    }

    return { sent, failed, invalidTokens };
  }
}
