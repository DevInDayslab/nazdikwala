"use client";

import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { useParams } from "next/navigation";

import { PaymentClaimedPanel } from "@/components/PaymentClaimedPanel";
import {
  asArray,
  asNumber,
  asRecord,
  asString,
  ErrorState,
  formatMinor,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/vendor/ui";
import { getApiErrorMessage, useAuth } from "@/features/auth/auth-context";
import {
  acceptOrder,
  assignPlatformDelivery,
  confirmDirectUpiRefund,
  getOrder,
  rejectOrder,
  updateOrderStatus,
} from "@/lib/vendor-api";

const NEXT_STATUS: Record<string, string> = {
  CONFIRMED: "PACKING",
  PACKING: "OUT_FOR_DELIVERY",
  OUT_FOR_DELIVERY: "DELIVERED",
};

export function OrderDetailView() {
  const params = useParams<{ orderId: string }>();
  const { vendor } = useAuth();
  const orderId = params.orderId;
  const [order, setOrder] = useState<Record<string, unknown> | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [deliveryRequested, setDeliveryRequested] = useState(false);
  const [refundConfirmed, setRefundConfirmed] = useState(false);
  const inflight = useRef(false);

  const load = useCallback(async () => {
    setError(null);
    try {
      const next = await getOrder(orderId);
      setOrder(next);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, [orderId]);

  useEffect(() => {
    void load();
  }, [load]);

  const vendorId = asString(order?.vendorId, vendor?.id ?? "");
  const actions = useMemo(
    () => asArray(order?.actions).filter((item): item is string => typeof item === "string"),
    [order],
  );
  const paymentMode = asString(order?.paymentMode);
  const paymentStatus = asString(order?.paymentStatus);
  const needsPayment =
    actions.includes("vendor_confirm_payment") ||
    (paymentMode === "DIRECT_UPI" &&
      (paymentStatus === "CUSTOMER_MARKED_PAID" || paymentStatus === "DISPUTED"));

  function run(nextStatus: string, action: () => Promise<unknown>) {
    if (!order || inflight.current) return;
    const previous = order;
    inflight.current = true;
    setError(null);
    setOrder({ ...previous, orderStatus: nextStatus });
    void action()
      .then(() => load())
      .catch((err) => {
        setOrder(previous);
        setError(getApiErrorMessage(err));
      })
      .finally(() => {
        inflight.current = false;
      });
  }

  function runSideEffect(
    apply: () => void,
    undo: () => void,
    action: () => Promise<unknown>,
  ) {
    if (inflight.current) return;
    inflight.current = true;
    setError(null);
    apply();
    void action()
      .then(() => load())
      .catch((err) => {
        undo();
        setError(getApiErrorMessage(err));
      })
      .finally(() => {
        inflight.current = false;
      });
  }

  if (loading) return <LoadingState />;
  if (!order) return <ErrorState message={error ?? "Order not found."} />;

  const bill = asRecord(order.bill);
  const items = asArray(order.items);
  const confirmation = asRecord(order.paymentConfirmation);
  const screenshot = asRecord(confirmation?.screenshot);

  return (
    <>
      <PageHeader
        title={asString(order.orderNumber, "Order")}
        description={asString(order.fulfillmentType)}
        action={<StatusBadge value={asString(order.orderStatus, "—")} />}
      />
      {error ? <ErrorState message={error} /> : null}
      <Panel title="Customer">
        <dl className="detail-grid">
          <div className="detail-row">
            <dt>Name</dt>
            <dd>{asString(asRecord(order.customer)?.name || order.customerName, "Customer")}</dd>
          </div>
          <div className="detail-row">
            <dt>Phone</dt>
            <dd>{asString(asRecord(order.customer)?.phone || order.customerPhone, "—")}</dd>
          </div>
          <div className="detail-row">
            <dt>Payment</dt>
            <dd>
              {paymentMode} · {paymentStatus}
            </dd>
          </div>
          <div className="detail-row">
            <dt>Total</dt>
            <dd>{formatMinor(asNumber(order.totalAmountMinor))}</dd>
          </div>
          {asString(order.riderName) ? (
            <div className="detail-row">
              <dt>Rider</dt>
              <dd>
                {asString(order.riderName)}
                {asString(order.riderPhone) ? ` · ${asString(order.riderPhone)}` : null}
              </dd>
            </div>
          ) : null}
        </dl>
      </Panel>
      <Panel title="Items">
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Item</th>
                <th>Qty</th>
                <th>Total</th>
              </tr>
            </thead>
            <tbody>
              {items.map((item, index) => {
                const row = asRecord(item);
                if (!row) return null;
                return (
                  <tr key={index}>
                    <td>{asString(row.name, "Item")}</td>
                    <td>{asNumber(row.quantity, 1)}</td>
                    <td>
                      {formatMinor(
                        asNumber(row.lineTotalMinor, asNumber(row.unitPriceMinor) * asNumber(row.quantity, 1)),
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
        <p className="muted small" style={{ marginTop: 12 }}>
          Tax {formatMinor(asNumber(bill?.taxAmountMinor))} · Delivery{" "}
          {formatMinor(asNumber(bill?.deliveryFeeMinor))}
        </p>
      </Panel>
      {needsPayment ? (
        <PaymentClaimedPanel
          onConfirmed={() => void load()}
          onDenied={() => void load()}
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
      ) : null}
      <Panel title="Actions">
        <div className="actions-row">
          {asString(order.orderStatus) === "PENDING_VENDOR_ACCEPTANCE" ? (
            <>
              <button
                className="primary-button"
                onClick={() => run("CONFIRMED", () => acceptOrder(vendorId, orderId))}
                type="button"
              >
                Accept
              </button>
              <button
                className="secondary-button"
                onClick={() => run("REJECTED", () => rejectOrder(vendorId, orderId))}
                type="button"
              >
                Reject
              </button>
            </>
          ) : null}
          {NEXT_STATUS[asString(order.orderStatus)] ? (
            <button
              className="primary-button"
              onClick={() => {
                const nextStatus = NEXT_STATUS[asString(order.orderStatus)];
                run(nextStatus, () => updateOrderStatus(vendorId, orderId, nextStatus));
              }}
              type="button"
            >
              Mark {NEXT_STATUS[asString(order.orderStatus)].replaceAll("_", " ")}
            </button>
          ) : null}
          <button
            className="secondary-button"
            onClick={() =>
              runSideEffect(
                () => setDeliveryRequested(true),
                () => setDeliveryRequested(false),
                () => assignPlatformDelivery(orderId),
              )
            }
            type="button"
          >
            {deliveryRequested ? "Delivery requested" : "Assign platform delivery"}
          </button>
          <button
            className="secondary-button"
            onClick={() =>
              runSideEffect(
                () => setRefundConfirmed(true),
                () => setRefundConfirmed(false),
                () => confirmDirectUpiRefund(orderId),
              )
            }
            type="button"
          >
            {refundConfirmed ? "Refund confirmed" : "Confirm refund"}
          </button>
        </div>
      </Panel>
    </>
  );
}
