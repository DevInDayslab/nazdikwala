"use client";

import {
  useCallback,
  useEffect,
  useRef,
  useState,
  type FormEvent,
} from "react";

import {
  BusyButtonLabel,
  ErrorState,
  IntegrationProgressBanner,
  LoadingState,
  PageHeader,
  Panel,
  PanelBusyOverlay,
  StatusBadge,
} from "@/components/vendor/ui";
import { getApiErrorMessage, useAuth } from "@/features/auth/auth-context";
import {
  billingBabaPartnerPingErrorMessage,
  type BillingBabaIntegrationStatus,
  type BillingBabaLinkPreview,
} from "@/lib/billing-baba-integration-types";
import { parseBillingBabaPairingPayload } from "@/lib/billing-baba-pairing";
import { BillingBabaConnectedPanel } from "@/features/integrations/billing-baba-connected-panel";
import { BillingBabaCatalogPanel } from "@/features/integrations/billing-baba-catalog-panel";
import { BillingBabaConnectedToolbar } from "@/features/integrations/billing-baba-connected-toolbar";
import { BillingBabaQrScanDialog } from "@/features/integrations/billing-baba-qr-scan-dialog";
import {
  BillingBabaRotateConfirmDialog,
  BillingBabaRotateRevealDialog,
} from "@/features/integrations/billing-baba-rotate-dialogs";
import {
  completeBillingBabaLink,
  disconnectBillingBaba,
  getBillingBabaIntegrationStatus,
  listProducts,
  pingBillingBabaPartner,
  previewBillingBabaLink,
  reconnectBillingBaba,
  resyncBillingBaba,
  rotateBillingBabaCredentials,
} from "@/lib/vendor-api";

type IntegrationStep = "dashboard" | "chooseMethod" | "confirm";

type BusyKind =
  | "idle"
  | "loading"
  | "preview"
  | "connect"
  | "resync"
  | "reconnect"
  | "disconnect"
  | "refresh"
  | "ping"
  | "rotate";

const CONNECTED_POLL_MS = 12_000;

function busyMessage(kind: BusyKind): string | null {
  switch (kind) {
    case "loading":
      return "Loading integration status…";
    case "preview":
      return "Checking your pairing code…";
    case "connect":
      return "Linking your store with Billing Baba…";
    case "resync":
      return "Syncing catalog and orders…";
    case "reconnect":
      return "Reconnecting integration…";
    case "disconnect":
      return "Disconnecting Billing Baba…";
    case "refresh":
      return "Refreshing status…";
    case "ping":
      return "Testing Billing Baba connection…";
    case "rotate":
      return "Rotating partner credentials…";
    default:
      return null;
  }
}

function apiMessage(error: unknown): string {
  const text = getApiErrorMessage(error);
  if (text.includes("401") || text.toLowerCase().includes("invalid")) {
    return "Invalid or expired pairing code. Generate a new code on Billing Baba.";
  }
  if (text.includes("409")) {
    return "This integration is already connected.";
  }
  if (
    text.includes("503") ||
    text.toLowerCase().includes("not configured") ||
    text.includes("INTEGRATION_NOT_CONFIGURED")
  ) {
    return "Billing Baba pairing is not configured on the server yet.";
  }
  if (text.includes("Internal Server Error") || text.includes("500")) {
    return "Billing Baba pairing failed on the server. Try again later.";
  }
  return text;
}

function formatLastSync(iso: string | undefined): string {
  if (!iso) return "Not yet";
  const dt = new Date(iso);
  if (Number.isNaN(dt.getTime())) return "Not yet";
  const now = new Date();
  if (
    dt.getFullYear() === now.getFullYear() &&
    dt.getMonth() === now.getMonth() &&
    dt.getDate() === now.getDate()
  ) {
    return `Today, ${dt.toLocaleTimeString(undefined, {
      hour: "2-digit",
      minute: "2-digit",
    })}`;
  }
  return dt.toLocaleDateString(undefined, {
    day: "numeric",
    month: "short",
    year: "numeric",
  });
}

export function BillingBabaIntegrationView() {
  const { vendor } = useAuth();
  const [step, setStep] = useState<IntegrationStep>("dashboard");
  const [status, setStatus] = useState<BillingBabaIntegrationStatus | null>(
    null,
  );
  const [preview, setPreview] = useState<BillingBabaLinkPreview | null>(null);
  const [busyKind, setBusyKind] = useState<BusyKind>("loading");
  const [completeInFlight, setCompleteInFlight] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [sixDigit, setSixDigit] = useState("");
  const [pastePayload, setPastePayload] = useState("");
  const [itemCount, setItemCount] = useState<number | null>(null);
  const [qrOpen, setQrOpen] = useState(false);
  const [codeModalOpen, setCodeModalOpen] = useState(false);
  const [rotateConfirmOpen, setRotateConfirmOpen] = useState(false);
  const [rotateReveal, setRotateReveal] = useState<{
    graceExpiresAt: string;
    partnerSecret?: string;
  } | null>(null);
  const [pingSuccessMessage, setPingSuccessMessage] = useState<string | null>(
    null,
  );

  const pairingEpoch = useRef(0);
  const completeInFlightRef = useRef(false);

  const connected = status?.connected === true;
  const isBusy = busyKind !== "idle" && busyKind !== "loading";
  const progressMessage = busyMessage(busyKind);

  const refresh = useCallback(
    async (silent = false) => {
      if (completeInFlightRef.current) return;
      const epoch = pairingEpoch.current;
      if (!silent) setBusyKind("refresh");
      setErrorMessage(null);
      try {
        const next = await getBillingBabaIntegrationStatus();
        if (epoch !== pairingEpoch.current) return;
        setStatus(next);
        if (next.connected) {
          setStep("dashboard");
          setPreview(null);
        }
      } catch (err) {
        if (epoch !== pairingEpoch.current) return;
        if (!silent) setErrorMessage(apiMessage(err));
      } finally {
        if (epoch === pairingEpoch.current) {
          setBusyKind("idle");
          setLoading(false);
        }
      }
    },
    [],
  );

  useEffect(() => {
    void refresh();
  }, [refresh]);

  useEffect(() => {
    if (!connected || step !== "dashboard" || completeInFlight) return;
    const timer = setInterval(() => void refresh(true), CONNECTED_POLL_MS);
    return () => clearInterval(timer);
  }, [connected, step, completeInFlight, refresh]);

  useEffect(() => {
    if (!connected) {
      setItemCount(null);
      return;
    }
    let cancelled = false;
    void listProducts()
      .then((result) => {
        if (!cancelled) setItemCount(result.data?.length ?? 0);
      })
      .catch(() => {
        if (!cancelled) setItemCount(null);
      });
    return () => {
      cancelled = true;
    };
  }, [connected]);

  function startConnect() {
    pairingEpoch.current += 1;
    setStep("chooseMethod");
    setPreview(null);
    setErrorMessage(null);
    setSixDigit("");
    setPastePayload("");
  }

  function cancelFlow() {
    pairingEpoch.current += 1;
    setStep("dashboard");
    setPreview(null);
    setErrorMessage(null);
    setCompleteInFlight(false);
    completeInFlightRef.current = false;
  }

  async function previewFromSixDigit(code?: string) {
    const digits = (code ?? sixDigit).replace(/\D/g, "");
    if (digits.length !== 6) {
      setErrorMessage("Code must be exactly six digits.");
      return;
    }
    setCodeModalOpen(false);
    await previewWithMaterial({ challengeCode: digits });
  }

  async function previewFromQrPayload(payload: string) {
    setQrOpen(false);
    const material = parseBillingBabaPairingPayload(payload);
    if (!material?.challengeCode || material.challengeCode.length !== 6) {
      setErrorMessage("Invalid QR. Generate a new pairing code on Billing Baba.");
      return;
    }
    await previewWithMaterial({
      linkChallengeId: material.linkChallengeId,
      challengeCode: material.challengeCode,
    });
  }

  async function previewFromPaste() {
    const material = parseBillingBabaPairingPayload(pastePayload);
    if (!material?.challengeCode || material.challengeCode.length !== 6) {
      setErrorMessage("Enter a valid pairing link or six-digit code.");
      return;
    }
    await previewWithMaterial({
      linkChallengeId: material.linkChallengeId,
      challengeCode: material.challengeCode,
    });
  }

  async function previewWithMaterial(input: {
    linkChallengeId?: string;
    challengeCode: string;
  }) {
    const epoch = pairingEpoch.current;
    setBusyKind("preview");
    setErrorMessage(null);
    try {
      const result = await previewBillingBabaLink({
        linkChallengeId: input.linkChallengeId,
        challengeCode: input.challengeCode,
      });
      if (epoch !== pairingEpoch.current) return;
      setPreview(result);
      setStep("confirm");
    } catch (err) {
      if (epoch !== pairingEpoch.current) return;
      setErrorMessage(apiMessage(err));
    } finally {
      if (epoch === pairingEpoch.current) setBusyKind("idle");
    }
  }

  async function confirmAndConnect() {
    if (!preview || completeInFlightRef.current) return;
    const epoch = pairingEpoch.current;
    completeInFlightRef.current = true;
    setCompleteInFlight(true);
    setBusyKind("connect");
    setErrorMessage(null);
    try {
      const next = await completeBillingBabaLink({
        linkChallengeId: preview.linkChallengeId,
        challengeCode: preview.challengeCode,
      });
      if (epoch !== pairingEpoch.current) return;
      setStatus(next);
      setStep("dashboard");
      setPreview(null);
      if (!next.connected) {
        await refresh(true);
      } else {
        void getBillingBabaIntegrationStatus()
          .then((latest) => {
            if (epoch === pairingEpoch.current) setStatus(latest);
          })
          .catch(() => {});
      }
    } catch (err) {
      if (epoch !== pairingEpoch.current) return;
      setErrorMessage(apiMessage(err));
    } finally {
      if (epoch === pairingEpoch.current) {
        completeInFlightRef.current = false;
        setCompleteInFlight(false);
        setBusyKind("idle");
      }
    }
  }

  async function handleResync() {
    if (!connected) {
      await refresh();
      return;
    }
    setBusyKind("resync");
    setErrorMessage(null);
    try {
      const next = await resyncBillingBaba();
      setStatus(next);
    } catch (err) {
      setErrorMessage(apiMessage(err));
    } finally {
      setBusyKind("idle");
    }
  }

  async function handleReconnect() {
    setBusyKind("reconnect");
    setErrorMessage(null);
    try {
      const next = await reconnectBillingBaba();
      setStatus(next);
    } catch (err) {
      setErrorMessage(apiMessage(err));
    } finally {
      setBusyKind("idle");
    }
  }

  async function handleTestConnection() {
    setBusyKind("ping");
    setErrorMessage(null);
    setPingSuccessMessage(null);
    try {
      await pingBillingBabaPartner();
      setPingSuccessMessage("Connection to Billing Baba is working.");
    } catch (err) {
      setErrorMessage(billingBabaPartnerPingErrorMessage(err));
    } finally {
      setBusyKind("idle");
    }
  }

  function openRotateConfirm() {
    setRotateConfirmOpen(true);
  }

  async function handleRotateConfirm() {
    setBusyKind("rotate");
    setErrorMessage(null);
    try {
      const result = await rotateBillingBabaCredentials();
      setRotateConfirmOpen(false);
      setRotateReveal({
        graceExpiresAt: result.graceExpiresAt,
        partnerSecret: result.partnerSecret,
      });
    } catch (err) {
      setErrorMessage(apiMessage(err));
    } finally {
      setBusyKind("idle");
    }
  }

  async function handleDisconnect() {
    if (
      !window.confirm(
        "Disconnect Billing Baba? You can pair again later from this page.",
      )
    ) {
      return;
    }
    const previous = status;
    setErrorMessage(null);
    setStatus({ connected: false });
    setStep("dashboard");
    try {
      await disconnectBillingBaba();
      await refresh(true);
    } catch (err) {
      const text = apiMessage(err);
      if (text.toLowerCase().includes("not connected")) {
        setStatus({ connected: false });
        await refresh(true);
        return;
      }
      setStatus(previous);
      setErrorMessage(text);
    }
  }

  const vendorName = vendor?.name ?? "Your store";
  const healthy =
    status?.linkHealth === "ok" && !(status?.lastError?.trim()?.length);

  return (
    <div className="integration-page">
      <PageHeader
        title="Integrations"
        description="Connect and manage third-party integrations for your store."
      />
      {loading ? (
        <LoadingState variant="integration" />
      ) : (
        <>
      {progressMessage ? (
        <IntegrationProgressBanner message={progressMessage} />
      ) : null}
      {pingSuccessMessage && connected ? (
        <IntegrationProgressBanner message={pingSuccessMessage} />
      ) : null}
      {errorMessage ? <ErrorState message={errorMessage} /> : null}

      <article className="integration-product-card">
        <div className="integration-product-copy">
          <h2>Billing Baba POS</h2>
          <p>
            Sync products, inventory, pricing and orders with Billing Baba.
          </p>
        </div>
        {connected ? (
          <BillingBabaConnectedToolbar
            busyKind={busyKind}
            className="integration-product-toolbar"
            isBusy={isBusy}
            onDisconnect={() => void handleDisconnect()}
            onResync={() => void handleResync()}
            onTestConnection={() => void handleTestConnection()}
            onRotateCredentials={openRotateConfirm}
            showRotate={status?.vendorRotateEnabled === true}
          />
        ) : !loading ? (
          <StatusBadge value="Not linked" />
        ) : null}
      </article>

      {!loading && connected && step === "dashboard" && status ? (
        <>
          <BillingBabaConnectedPanel
            busy={isBusy}
            busyKind={busyKind}
            healthy={healthy}
            itemCount={itemCount}
            onDisconnect={() => void handleDisconnect()}
            onReconnect={() => void handleReconnect()}
            onResync={() => void handleResync()}
            onTestConnection={() => void handleTestConnection()}
            onRotateCredentials={openRotateConfirm}
            showRotate={status?.vendorRotateEnabled === true}
            status={status}
            vendor={vendor}
          />
          <BillingBabaCatalogPanel />
        </>
      ) : null}

      {!loading && !connected && step === "dashboard" ? (
        <Panel title="Get started">
          <p className="muted" style={{ lineHeight: 1.45 }}>
            Connect to sync supported catalog and orders with Billing Baba.
          </p>
          <div className="actions-row" style={{ marginTop: 16 }}>
            <button
              className="primary-button"
              disabled={isBusy}
              onClick={startConnect}
              type="button"
            >
              Connect Billing Baba
            </button>
          </div>
        </Panel>
      ) : null}

      {!loading && !connected && step === "chooseMethod" ? (
        <Panel title="Pair with Billing Baba">
          <div
            className={
              busyKind === "preview"
                ? "panel-busy-wrap is-busy"
                : "panel-busy-wrap"
            }
          >
            {busyKind === "preview" ? (
              <PanelBusyOverlay message="Checking your pairing code…" />
            ) : null}
          <ol className="integration-steps">
            <li>On Billing Baba desktop: Settings → Gloxal → Connect.</li>
            <li>Scan the QR code or enter the six-digit pairing code.</li>
          </ol>
          <div className="button-stack">
            <button
              className="primary-button"
              disabled={isBusy}
              onClick={() => setQrOpen(true)}
              type="button"
            >
              Scan QR code
            </button>
            <button
              className="secondary-button"
              disabled={isBusy}
              onClick={() => setCodeModalOpen(true)}
              type="button"
            >
              Enter 6-digit code
            </button>
          </div>
          <details className="integration-paste-details">
            <summary>Paste pairing link (optional)</summary>
            <label className="field">
              <span>Pairing link or QR payload</span>
              <input
                onChange={(event) => setPastePayload(event.target.value)}
                placeholder="billingbaba://pairing/v1/…"
                value={pastePayload}
              />
            </label>
            <button
              className="ghost-button small"
              disabled={isBusy || !pastePayload.trim()}
              onClick={() => void previewFromPaste()}
              type="button"
            >
              <BusyButtonLabel
                busy={busyKind === "preview"}
                busyLabel="Checking…"
                label="Use pasted link"
              />
            </button>
          </details>
          <button
            className="ghost-button small"
            onClick={cancelFlow}
            style={{ marginTop: 12 }}
            type="button"
          >
            Cancel
          </button>
          </div>
        </Panel>
      ) : null}

      {!loading && !connected && step === "confirm" && preview ? (
        <Panel title="Confirm connection">
          <div
            className={
              completeInFlight ? "panel-busy-wrap is-busy" : "panel-busy-wrap"
            }
          >
            {completeInFlight ? (
              <PanelBusyOverlay message="Linking your store with Billing Baba…" />
            ) : null}
            <p className="muted small">
              Review the businesses below, then confirm to link.
            </p>
            <div className="integration-identity-grid">
              <IdentityCard
                accent="#2563eb"
                label="Billing Baba"
                name={preview.businessDisplayName}
              />
              <IdentityCard
                accent="var(--nazdikwala-orange)"
                label="Gloxal"
                name={vendorName}
              />
            </div>
            <p className="muted small">
              Code expires {formatLastSync(preview.expiresAt)}
            </p>
            <button
              className="primary-button"
              disabled={isBusy || completeInFlight}
              onClick={() => void confirmAndConnect()}
              style={{ marginTop: 16, width: "100%" }}
              type="button"
            >
              <BusyButtonLabel
                busy={busyKind === "connect"}
                busyLabel="Connecting…"
                label="Confirm & connect"
              />
            </button>
            <button
              className="ghost-button small"
              disabled={completeInFlight}
              onClick={cancelFlow}
              style={{ marginTop: 8 }}
              type="button"
            >
              Cancel
            </button>
          </div>
        </Panel>
      ) : null}

      <BillingBabaQrScanDialog
        onClose={() => setQrOpen(false)}
        onScanned={(payload) => void previewFromQrPayload(payload)}
        open={qrOpen}
      />

      {codeModalOpen ? (
        <div className="modal-backdrop" role="presentation">
          <form
            aria-labelledby="bb-code-title"
            aria-busy={busyKind === "preview"}
            aria-modal="true"
            className={`modal-card${
              busyKind === "preview" ? " modal-card-busy" : ""
            }`}
            onSubmit={(event: FormEvent) => {
              event.preventDefault();
              void previewFromSixDigit();
            }}
            role="dialog"
          >
            <h2 id="bb-code-title">Enter pairing code</h2>
            <p className="muted small">
              Use the six-digit code shown on Billing Baba.
            </p>
            <label className="field">
              <span className="sr-only">Six-digit code</span>
              <input
                autoComplete="one-time-code"
                className="integration-code-input"
                inputMode="numeric"
                maxLength={6}
                onChange={(event) =>
                  setSixDigit(event.target.value.replace(/\D/g, "").slice(0, 6))
                }
                placeholder="000000"
                value={sixDigit}
              />
            </label>
            {busyKind === "preview" ? (
              <IntegrationProgressBanner message="Checking your pairing code…" />
            ) : null}
            <div className="modal-actions">
              <button
                className="primary-button"
                disabled={isBusy || sixDigit.length !== 6}
                type="submit"
              >
                <BusyButtonLabel
                  busy={busyKind === "preview"}
                  busyLabel="Checking…"
                  label="Continue"
                />
              </button>
              <button
                className="secondary-button"
                onClick={() => setCodeModalOpen(false)}
                type="button"
              >
                Cancel
              </button>
            </div>
          </form>
        </div>
      ) : null}

      <BillingBabaRotateConfirmDialog
        busy={busyKind === "rotate"}
        onCancel={() => setRotateConfirmOpen(false)}
        onConfirm={() => void handleRotateConfirm()}
        open={rotateConfirmOpen}
      />
      <BillingBabaRotateRevealDialog
        graceExpiresAt={rotateReveal?.graceExpiresAt ?? ""}
        onClose={() => setRotateReveal(null)}
        open={rotateReveal !== null}
        partnerSecret={rotateReveal?.partnerSecret}
      />
        </>
      )}
  </div>
  );
}

function IdentityCard({
  accent,
  label,
  name,
}: {
  accent: string;
  label: string;
  name: string;
}) {
  return (
    <div className="integration-identity-card">
      <span className="integration-identity-accent" style={{ background: accent }} />
      <div>
        <p className="muted small">{label}</p>
        <p className="integration-identity-name">{name}</p>
      </div>
    </div>
  );
}
