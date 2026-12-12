import type { IntegrationConfig } from "../config/integration.config.js";
import { resolveBillingBabaPlatformRequestUrl } from "../utils/integration-platform-url.js";
import { signBillingBabaPlatformRequest } from "./billing-baba-platform-client.js";
import { IntegrationAppError } from "./integration-app-error.js";
import { mapBillingBabaLinkPeerError } from "./billing-baba-link-errors.js";

export type BbLinkPreviewResponse = {
  schema_version: number;
  link_challenge_id: string;
  billing_baba_business_id: string;
  business_display_name: string;
  business_logo_url?: string;
  expires_at: string;
};

export type BbLinkAuthorizeResponse = {
  schema_version: number;
  authorization_code: string;
  integration_id: string;
  billing_baba_business_id: string;
  business_display_name: string;
  business_logo_url?: string;
  expires_at: string;
};

export type BbLinkCompleteResponse = {
  schema_version: number;
  integration_id: string;
  status: string;
  billing_baba_business_id: string;
  partner_credentials_issued: boolean;
  partner_secret?: string;
};

export class BillingBabaApiClient {
  constructor(
    private readonly integration: IntegrationConfig,
    private readonly databaseUrl: string,
    private readonly baseUrl: string,
  ) {}

  async linkPreview(body: {
    schema_version: number;
    link_challenge_id?: string;
    challenge_code?: string;
  }): Promise<BbLinkPreviewResponse> {
    return this.postPlatform<BbLinkPreviewResponse>(
      "/integrations/nazdikwala/link/preview",
      body,
    );
  }

  async linkAuthorize(body: {
    schema_version: number;
    link_challenge_id: string;
    challenge_code: string;
    nazdikwala_vendor_id: string;
    idempotency_key: string;
  }): Promise<BbLinkAuthorizeResponse> {
    return this.postPlatform<BbLinkAuthorizeResponse>(
      "/integrations/nazdikwala/link/authorize",
      body,
    );
  }

  async linkedBusinessDisplay(body: {
    schema_version: number;
    nazdikwala_vendor_id: string;
  }): Promise<{ business_display_name: string; business_logo_url?: string }> {
    return this.postPlatform<{
      business_display_name: string;
      business_logo_url?: string;
    }>(
      "/integrations/nazdikwala/platform/linked-business-display",
      body,
    );
  }

  async refreshVendorDisplayOnBillingBaba(body: {
    schema_version: number;
    nazdikwala_vendor_id: string;
  }): Promise<{ ok: boolean }> {
    return this.postPlatform<{ ok: boolean }>(
      "/integrations/nazdikwala/platform/refresh-vendor-display",
      body,
    );
  }

  async platformDisconnect(body: {
    schema_version: number;
    nazdikwala_vendor_id: string;
  }): Promise<{ ok: boolean; status: string }> {
    return this.postPlatform<{ ok: boolean; status: string }>(
      "/integrations/nazdikwala/platform/disconnect",
      body,
    );
  }

  async fetchVendorLinkState(nazdikwalaVendorId: string): Promise<{
    connected: boolean;
    status: string;
    integration_id: string | null;
  } | null> {
    try {
      return await this.postPlatform<{
        connected: boolean;
        status: string;
        integration_id: string | null;
      }>("/integrations/nazdikwala/platform/link-state", {
        schema_version: 1,
        nazdikwala_vendor_id: nazdikwalaVendorId,
      });
    } catch {
      return null;
    }
  }

  async linkComplete(body: {
    schema_version: number;
    authorization_code: string;
    nazdikwala_vendor_id: string;
    integration_id: string;
    idempotency_key: string;
    nazdikwala_vendor_display_name?: string;
    nazdikwala_public_shop_id?: string;
    nazdikwala_vendor_city?: string | null;
    nazdikwala_vendor_state?: string | null;
    nazdikwala_vendor_image_url?: string | null;
    nazdikwala_vendor_verified?: boolean;
    nazdikwala_business_type?: string | null;
    nazdikwala_partner_secret?: string;
  }): Promise<BbLinkCompleteResponse> {
    return this.postPlatform<BbLinkCompleteResponse>(
      "/integrations/nazdikwala/link/complete",
      body,
    );
  }

  private async postPlatform<T>(path: string, body: unknown): Promise<T> {
    const { headers, payload } = await signBillingBabaPlatformRequest(
      this.integration,
      body,
    );
    const url = resolveBillingBabaPlatformRequestUrl(this.baseUrl, path);
    let response: Response;
    try {
      response = await fetch(url, {
        method: "POST",
        headers,
        body: payload,
      });
    } catch {
      throw new IntegrationAppError(
        "INTEGRATION_PEER_ERROR",
        "Failed to reach Billing Baba API",
        502,
        true,
      );
    }

    const text = await response.text();
    let json: unknown;
    try {
      json = text ? JSON.parse(text) : {};
    } catch {
      throw new IntegrationAppError(
        "INTEGRATION_PEER_ERROR",
        "Invalid response from Billing Baba API",
        502,
        true,
      );
    }

    if (!response.ok) {
      const err = json as {
        error?: { code?: string; message?: string; retryable?: boolean };
        code?: string;
        message?: string;
      };
      const code = err.error?.code ?? err.code ?? "INTEGRATION_PEER_ERROR";
      const message =
        err.error?.message ?? err.message ?? `Billing Baba returned ${response.status}`;
      const retryable =
        err.error?.retryable ?? (response.status >= 500 || response.status === 429);
      if (path.includes("/link/")) {
        throw mapBillingBabaLinkPeerError(code, message, response.status, retryable);
      }
      throw new IntegrationAppError(code, message, response.status, retryable);
    }

    const data = json as { data?: T } & T;
    if (data.data !== undefined) {
      return data.data as T;
    }
    return data as T;
  }
}
