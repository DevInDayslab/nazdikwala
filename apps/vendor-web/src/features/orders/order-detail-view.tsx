"use client";

import Link from "next/link";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { useParams, useRouter } from "next/navigation";

import { PaymentClaimedPanel } from "@/components/PaymentClaimedPanel";
import { MediaThumb } from "@/components/vendor/media-thumb";
import {
  asArray,
  asNumber,
  asRecord,
  asString,
  ErrorState,
  formatMinor,
  LoadingState,
  StatusBadge,
} from "@/components/vendor/ui";
import { getApiErrorMessage, useAuth } from "@/features/auth/auth-context";
import {
  acceptOrder,
  assignPlatformDelivery,
  confirmDirectUpiRefund,
  getOrder,
  listProducts,
  rejectOrder,
  updateOrderStatus,
} from "@/lib/vendor-api";
import { paintThenSync } from "@/lib/optimistic";
import {
  canAssignPlatformDelivery,
  canMarkDispatch,
  canMarkReady,
  customerInitials,
  deliveredStepLabel,
  digitsPhoneE164,
  dispatchActionLabel,
  dispatchTargetStatus,
  isOrderDetailExitError,
  isPaymentBlockingFulfillment,
  isTerminalOrderStatus,
  markReadyActionLabel,
  markReadyTargetStatus,
  paymentModeLabel,
  paymentStatusLabel,
  pendingRefundIdFromOrder,
  preparingStepLabel,
  showOutForDeliveryStep,
  showPreparingStep,
  statusTimelineHeadline,
  stepForOrderStatus,
  stepVisualState,
  timelineCurrentStep,
  vendorFulfillmentLabel,
  type FulfillmentStep,
  type OrderFulfillmentContext,
} from "@/lib/vendor-order-detail";

type TimelineStep = { id: string; label: string; step: FulfillmentStep };

function WhatsAppIcon() {
  return (
    <svg aria-hidden viewBox="0 0 24 24" width="14" height="14" fill="currentColor">
      <path d="M17.472 14.382c-.297-.149-1.758-.867-2.03-.967-.273-.099-.471-.148-.67.15-.197.297-.767.966-.94 1.164-.173.199-.347.223-.644.075-.297-.15-1.255-.463-2.39-1.475-.883-.788-1.48-1.761-1.653-2.059-.173-.297-.018-.458.13-.606.134-.133.298-.347.446-.52.149-.174.198-.298.298-.497.099-.198.05-.371-.025-.52-.075-.149-.669-1.612-.916-2.207-.242-.579-.487-.5-.669-.51-.173-.008-.371-.01-.57-.01-.198 0-.52.074-.792.372-.272.297-1.04 1.016-1.04 2.479 0 1.462 1.065 2.875 1.213 3.074.149.198 2.096 3.2 5.077 4.487.709.306 1.262.489 1.694.625.712.227 1.36.195 1.871.118.571-.085 1.758-.719 2.006-1.413.248-.694.248-1.289.173-1.413-.074-.124-.272-.198-.57-.347m-5.421 7.403h-.004a9.87 9.87 0 01-5.031-1.378l-.361-.214-3.741.982.998-3.648-.235-.374a9.86 9.86 0 01-1.51-5.26c.001-5.45 4.436-9.884 9.888-9.884 2.64 0 5.122 1.03 6.988 2.898a9.825 9.825 0 012.893 6.994c-.003 5.45-4.435 9.884-9.885 9.884m8.413-18.297A11.815 11.815 0 0012.05 0C5.495 0 .16 5.335.157 11.892c0 2.096.547 4.142 1.588 5.945L.057 24l6.305-1.654a11.882 11.882 0 005.683 1.448h.005c6.554 0 11.89-5.335 11.893-11.893a11.821 11.821 0 00-3.48-8.413z" />
    </svg>
  );
}

function mergeOrderFromResponse(
  previous: Record<string, unknown>,
  result: unknown,
  patch: Record<string, unknown>,
): Record<string, unknown> {
  if (result && typeof result === "object" && !Array.isArray(result)) {
    const row = asRecord(result);
    if (row?.orderStatus) {
      return { ...previous, ...row };
    }
    const nested = asRecord(row?.order);
    if (nested?.orderStatus) {
      return { ...previous, ...nested };
    }
  }
  return { ...previous, ...patch };
}

function OrderStepper({
  steps,
  current,
  terminal,
  terminalLabel,
}: {
  steps: TimelineStep[];
  current: FulfillmentStep | null;
  terminal: boolean;
  terminalLabel?: string;
}) {
  if (terminal && terminalLabel) {
    return (
      <div className="order-detail-stepper order-detail-stepper-terminal">
        <span className="order-detail-step order-detail-step-stopped">{terminalLabel}</span>
      </div>
    );
  }

  return (
    <ol className="order-detail-stepper">
      {steps.map((item, index) => {
        const state = stepVisualState(item.step, current);
        return (
          <li
            className={`order-detail-step order-detail-step-${state}`}
            key={item.id}
          >
            <span className="order-detail-step-dot" />
            <span className="order-detail-step-label">{item.label}</span>
            {index < steps.length - 1 ? <span className="order-detail-step-line" aria-hidden /> : null}
          </li>
        );
      })}
    </ol>
  );
}

function OrderDetailExitDialog({
  message,
  onClose,
  open,
  title,
}: {
  open: boolean;
  title: string;
  message: string;
  onClose: () => void;
}) {
  if (!open) return null;

  return (
    <div className="modal-backdrop modal-backdrop-elevated" role="presentation">
      <div
        aria-modal="true"
        className="modal-card confirm-dialog"
        role="alertdialog"
      >
        <h2>{title}</h2>
        <p className="muted small">{message}</p>
        <div className="modal-actions confirm-dialog-actions">
          <button className="primary-button" onClick={onClose} type="button">
            Back to orders
          </button>
        </div>
      </div>
    </div>
  );
}

export function OrderDetailView() {
  const params = useParams<{ orderId: string }>();
  const router = useRouter();
  const { vendor } = useAuth();
  const orderId = params.orderId;
  const [order, setOrder] = useState<Record<string, unknown> | null>(null);
  const [productImages, setProductImages] = useState<Map<string, string>>(new Map());
  const [error, setError] = useState<string | null>(null);
  const [exitDialog, setExitDialog] = useState<{ title: string; message: string } | null>(
    null,
  );
  const [loading, setLoading] = useState(true);
  const syncEpoch = useRef(0);

  const leaveToOrders = useCallback(() => {
    setExitDialog(null);
    router.push("/orders");
  }, [router]);

  const promptExitToOrders = useCallback(
    (message: string, title = "Order unavailable") => {
      setError(null);
      setExitDialog({ title, message });
    },
    [],
  );

  const handleOrderError = useCallback(
    (err: unknown) => {
      const message = getApiErrorMessage(err);
      if (isOrderDetailExitError(message)) {
        promptExitToOrders(
          message,
          message.toLowerCase().includes("expired") ? "Order expired" : "Order unavailable",
        );
        return;
      }
      setError(message);
    },
    [promptExitToOrders],
  );

  const load = useCallback(async () => {
    setError(null);
    try {
      const next = await getOrder(orderId);
      setOrder(next);
      if (asString(next.orderStatus) === "EXPIRED") {
        promptExitToOrders(
          "This order request has expired and is no longer available to accept.",
          "Order expired",
        );
      }
    } catch (err) {
      handleOrderError(err);
    } finally {
      setLoading(false);
    }
  }, [orderId, handleOrderError, promptExitToOrders]);

  const syncOrderInBackground = useCallback(() => {
    const epoch = ++syncEpoch.current;
    void getOrder(orderId)
      .then((next) => {
        if (epoch === syncEpoch.current) setOrder(next);
      })
      .catch(() => {
        /* Keep optimistic UI if refresh fails. */
      });
  }, [orderId]);

  useEffect(() => {
    void load();
  }, [load]);

  useEffect(() => {
    let cancelled = false;
    void listProducts()
      .then((result) => {
        if (cancelled) return;
        const map = new Map<string, string>();
        for (const item of result.data ?? []) {
          const row = asRecord(item);
          if (!row) continue;
          const id = asString(row.id);
          const url = asString(row.imageUrl);
          if (id && url) map.set(id, url);
        }
        setProductImages(map);
      })
      .catch(() => {
        /* Items still render without photos. */
      });
    return () => {
      cancelled = true;
    };
  }, []);

  const vendorId = asString(order?.vendorId, vendor?.id ?? "");
  const actions = useMemo(
    () => asArray(order?.actions).filter((item): item is string => typeof item === "string"),
    [order],
  );

  function runStatus(nextStatus: string, action: () => Promise<unknown>) {
    if (!order) return;
    const previous = order;
    const patch = { orderStatus: nextStatus };
    paintThenSync(
      () => {
        setError(null);
        setOrder(mergeOrderFromResponse(previous, null, patch));
      },
      () =>
        action().then((result) => {
          setOrder(mergeOrderFromResponse(previous, result, patch));
          syncOrderInBackground();
        }),
      () => setOrder(previous),
      (err) => handleOrderError(err),
    );
  }

  function runSideEffect(
    apply: () => void,
    undo: () => void,
    action: () => Promise<unknown>,
  ) {
    paintThenSync(
      () => {
        setError(null);
        apply();
      },
      () =>
        action().then((result) => {
          setOrder((current) => {
            if (!current) return current;
            return mergeOrderFromResponse(current, result, {});
          });
          syncOrderInBackground();
        }),
      undo,
      (err) => handleOrderError(err),
    );
  }

  function onPaymentSettled(received: boolean) {
    setOrder((current) => {
      if (!current) return current;
      const nextStatus = received ? "VENDOR_PAYMENT_CONFIRMED" : "DISPUTED";
      const nextActions = asArray(current.actions).filter(
        (item) => item !== "vendor_confirm_payment",
      );
      return {
        ...current,
        paymentStatus: nextStatus,
        actions: nextActions,
      };
    });
    syncOrderInBackground();
  }

  if (loading) return <LoadingState />;
  if (!order) return <ErrorState message={error ?? "Order not found."} />;

  const bill = asRecord(order.bill);
  const items = asArray(order.items);
  const confirmation = asRecord(order.paymentConfirmation);
  const screenshot = asRecord(confirmation?.screenshot);
  const delivery = asRecord(order.delivery);

  const orderStatus = asString(order.orderStatus);
  const fulfillmentType = asString(order.fulfillmentType);
  const paymentMode = asString(order.paymentMode);
  const paymentStatus = asString(order.paymentStatus);
  const needsPreparation = order.needsPreparation !== false;
  const currentStep = stepForOrderStatus(orderStatus);
  const timelineStep = timelineCurrentStep(orderStatus);

  const fulfillmentCtx: OrderFulfillmentContext = {
    orderStatus,
    fulfillmentType,
    paymentMode,
    paymentStatus,
    needsPreparation,
    currentStep,
  };

  const customerName = asString(
    asRecord(order.customer)?.name || order.customerName,
    "Customer",
  );
  const customerPhone = asString(
    asRecord(order.customer)?.phone || order.customerPhone,
    "",
  );
  const customerPhoto = asString(asRecord(order.customer)?.imageUrl);
  const phoneE164 = digitsPhoneE164(customerPhone);
  const whatsappDigits = phoneE164.replace(/\D/g, "");

  const needsPayment =
    actions.includes("vendor_confirm_payment") ||
    (paymentMode === "DIRECT_UPI" &&
      (paymentStatus === "CUSTOMER_MARKED_PAID" || paymentStatus === "DISPUTED"));

  const pendingRefundId = pendingRefundIdFromOrder(order);
  const platformDeliveryStatus = asString(delivery?.status) || null;
  const showAssignDelivery = canAssignPlatformDelivery({
    orderStatus,
    fulfillmentType,
    platformDeliveryStatus,
  });

  const timelineSteps: TimelineStep[] = [
    { id: "accepted", label: statusTimelineHeadline(orderStatus), step: "accepted" },
  ];
  if (showPreparingStep(fulfillmentCtx)) {
    timelineSteps.push({
      id: "preparing",
      label: preparingStepLabel(fulfillmentCtx),
      step: "preparing",
    });
  }
  if (showOutForDeliveryStep(fulfillmentCtx)) {
    timelineSteps.push({
      id: "dispatch",
      label: "Out for delivery",
      step: "out_for_delivery",
    });
  }
  timelineSteps.push({
    id: "done",
    label: deliveredStepLabel(fulfillmentCtx),
    step: "delivered",
  });

  const readyTarget = markReadyTargetStatus(fulfillmentCtx);
  const showReadyButton = canMarkReady(fulfillmentCtx) && readyTarget;
  const showDispatchButton = canMarkDispatch(fulfillmentCtx);

  const terminal = isTerminalOrderStatus(orderStatus);
  const paymentBlocksFulfillment = isPaymentBlockingFulfillment(fulfillmentCtx);
  const wouldMarkReady =
    canMarkReady(fulfillmentCtx) && Boolean(markReadyTargetStatus(fulfillmentCtx));
  const wouldMarkDispatch = canMarkDispatch(fulfillmentCtx);

  return (
    <>
    <div className="order-detail-layout">
      <Link className="page-back-link" href="/orders">
        ← Back to orders
      </Link>

      <header className="order-detail-hero panel">
        <div className="order-detail-hero-top">
          <div className="order-detail-hero-title">
            <MediaThumb
              className="order-detail-customer-thumb"
              fallback="initials"
              imageUrl={customerPhoto}
              initials={customerInitials(customerName)}
            />
            <div>
              <p className="order-detail-kicker">Order</p>
              <h1 className="order-detail-order-no">{asString(order.orderNumber, "Order")}</h1>
            </div>
          </div>
          <div className="order-detail-hero-actions">
            {customerPhone ? (
              <a
                className="order-detail-contact-chip order-detail-contact-chip-wa"
                href={`https://wa.me/${whatsappDigits}`}
                rel="noreferrer"
                target="_blank"
              >
                <WhatsAppIcon />
                WhatsApp
              </a>
            ) : null}
            <StatusBadge value={orderStatus || "—"} />
          </div>
        </div>

        <div className="order-detail-meta-row">
          <div className="order-detail-meta-item">
            <span className="order-detail-meta-label">Customer</span>
            <span className="order-detail-meta-value">{customerName}</span>
          </div>
          <div className="order-detail-meta-item">
            <span className="order-detail-meta-label">Phone</span>
            {customerPhone ? (
              <span className="order-detail-meta-value">{customerPhone}</span>
            ) : (
              <span className="order-detail-meta-value">—</span>
            )}
          </div>
          <div className="order-detail-meta-item">
            <span className="order-detail-meta-label">Pickup / delivery</span>
            <span className="order-detail-meta-value order-detail-fulfillment-badge">
              {vendorFulfillmentLabel(fulfillmentType)}
            </span>
          </div>
          <div className="order-detail-meta-item">
            <span className="order-detail-meta-label">Payment</span>
            <span className="order-detail-meta-value order-detail-meta-payment">
              {paymentModeLabel(paymentMode)} ·{" "}
              {paymentStatus ? paymentStatusLabel(paymentStatus) : "—"}
            </span>
          </div>
          <div className="order-detail-meta-item">
            <span className="order-detail-meta-label">Total</span>
            <span className="order-detail-meta-value order-detail-total">
              {formatMinor(asNumber(order.totalAmountMinor))}
            </span>
          </div>
        </div>
      </header>

      {error && !exitDialog ? <ErrorState message={error} /> : null}

      <div className="order-detail-body">
      <section className="panel order-detail-progress-panel">
        <p className="panel-kicker">Progress</p>
        <OrderStepper
          current={timelineStep}
          steps={timelineSteps}
          terminal={terminal}
          terminalLabel={statusTimelineHeadline(orderStatus)}
        />
        {isPaymentBlockingFulfillment(fulfillmentCtx) ? (
          <p className="order-detail-payment-hint muted small">
            Confirm payment before marking this order ready.
          </p>
        ) : null}
        {fulfillmentType === "PARTNER_DELIVERY" && platformDeliveryStatus ? (
          <p className="muted small" style={{ marginTop: 8 }}>
            Platform delivery: {platformDeliveryStatus}
            {asString(delivery?.partnerName)
              ? ` · ${asString(delivery?.partnerName)}`
              : null}
          </p>
        ) : null}
      </section>

      <section className="panel order-detail-items-panel order-detail-items-panel--grow">
        <p className="panel-kicker">Items</p>
        <ul className="order-detail-item-list">
          {items.map((item, index) => {
            const row = asRecord(item);
            if (!row) return null;
            const productId = asString(row.productId);
            const imageUrl =
              productImages.get(productId) ?? (asString(row.imageUrl) || null);
            const name = asString(row.name, "Item");
            const qty = asNumber(row.quantity, 1);
            return (
              <li className="order-detail-item-row" key={asString(row.id, `${index}`)}>
                <MediaThumb
                  className="order-detail-item-thumb"
                  fallback="icon"
                  imageUrl={imageUrl}
                  initials={name.slice(0, 2).toUpperCase()}
                />
                <div className="order-detail-item-copy">
                  <span className="order-detail-item-name">{name}</span>
                  <span className="muted small">Qty {qty}</span>
                </div>
                <span className="order-detail-item-price">
                  {formatMinor(
                    asNumber(
                      row.lineTotalMinor,
                      asNumber(row.unitPriceMinor) * qty,
                    ),
                  )}
                </span>
              </li>
            );
          })}
        </ul>
        <footer className="order-detail-bill-footer">
          <span className="muted small">
            Tax {formatMinor(asNumber(bill?.taxAmountMinor))} · Delivery{" "}
            {formatMinor(asNumber(bill?.deliveryFeeMinor))}
          </span>
          <span className="order-detail-bill-total">
            Total {formatMinor(asNumber(order.totalAmountMinor))}
          </span>
        </footer>
      </section>
      </div>

      {needsPayment ? (
        <div className="order-detail-payment-wrap">
          <PaymentClaimedPanel
            className="order-detail-payment-panel"
            onConfirmed={() => onPaymentSettled(true)}
            onDenied={() => onPaymentSettled(false)}
            onSettleFailed={syncOrderInBackground}
            order={{
              id: asString(order.id),
              orderNumber: asString(order.orderNumber),
              vendorId,
              paymentStatus,
              totalAmountMinor: asNumber(order.totalAmountMinor),
              paymentConfirmation: confirmation
                ? {
                    status: asString(confirmation.status),
                    screenshotAssetId: asString(confirmation.screenshotAssetId) || null,
                    screenshot: screenshot
                      ? {
                          assetId: asString(screenshot.assetId),
                          url: asString(screenshot.url) || null,
                          mimeType: asString(screenshot.mimeType),
                          status: asString(screenshot.status),
                        }
                      : null,
                    claimedAt: asString(confirmation.claimedAt),
                    capturedAt: asString(confirmation.capturedAt) || null,
                  }
                : null,
            }}
          />
        </div>
      ) : null}
    </div>

      {!terminal ? (
        <footer className="order-detail-dock" role="toolbar" aria-label="Order actions">
          <div className="order-detail-dock-inner">
            {orderStatus === "PENDING_VENDOR_ACCEPTANCE" ? (
              <>
                <button
                  className="primary-button order-detail-dock-btn"
                  onClick={() =>
                    runStatus("CONFIRMED", () => acceptOrder(vendorId, orderId))
                  }
                  type="button"
                >
                  Accept order
                </button>
                <button
                  className="secondary-button order-detail-dock-btn order-detail-dock-btn-danger"
                  onClick={() =>
                    runStatus("REJECTED", () => rejectOrder(vendorId, orderId))
                  }
                  type="button"
                >
                  Cancel order
                </button>
              </>
            ) : null}

            {paymentBlocksFulfillment && (wouldMarkReady || wouldMarkDispatch) ? (
              <button
                className="primary-button order-detail-dock-btn"
                disabled
                title="Confirm payment first"
                type="button"
              >
                {wouldMarkDispatch
                  ? dispatchActionLabel(fulfillmentCtx)
                  : markReadyActionLabel(fulfillmentCtx)}
              </button>
            ) : null}

            {!paymentBlocksFulfillment && showReadyButton && readyTarget ? (
              <button
                className="primary-button order-detail-dock-btn"
                onClick={() =>
                  runStatus(readyTarget, () =>
                    updateOrderStatus(vendorId, orderId, readyTarget),
                  )
                }
                type="button"
              >
                {markReadyActionLabel(fulfillmentCtx)}
              </button>
            ) : null}

            {!paymentBlocksFulfillment && showDispatchButton ? (
              <button
                className="primary-button order-detail-dock-btn"
                onClick={() => {
                  const next = dispatchTargetStatus(fulfillmentCtx);
                  runStatus(next, () => updateOrderStatus(vendorId, orderId, next));
                }}
                type="button"
              >
                {dispatchActionLabel(fulfillmentCtx)}
              </button>
            ) : null}

            {pendingRefundId ? (
              <button
                className="secondary-button order-detail-dock-btn"
                onClick={() =>
                  runSideEffect(
                    () => {},
                    () => {},
                    () => confirmDirectUpiRefund(orderId),
                  )
                }
                type="button"
              >
                Confirm refund
              </button>
            ) : null}

            {showAssignDelivery ? (
              <button
                className="secondary-button order-detail-dock-btn"
                onClick={() =>
                  runSideEffect(
                    () => {},
                    () => {},
                    () => assignPlatformDelivery(orderId),
                  )
                }
                type="button"
              >
                Assign delivery partner
              </button>
            ) : null}
          </div>
        </footer>
      ) : null}

      <OrderDetailExitDialog
        message={exitDialog?.message ?? ""}
        onClose={leaveToOrders}
        open={exitDialog !== null}
        title={exitDialog?.title ?? ""}
      />
    </>
  );
}
