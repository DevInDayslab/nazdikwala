"use client";

import { useCallback, useEffect, useRef, useState } from "react";

import { parseBillingBabaPairingPayload } from "@/lib/billing-baba-pairing";

type BillingBabaQrScanDialogProps = {
  open: boolean;
  onClose: () => void;
  onScanned: (payload: string) => void;
};

type BarcodeDetectorLike = {
  detect: (source: ImageBitmapSource) => Promise<Array<{ rawValue?: string }>>;
};

export function BillingBabaQrScanDialog({
  open,
  onClose,
  onScanned,
}: BillingBabaQrScanDialogProps) {
  const videoRef = useRef<HTMLVideoElement>(null);
  const [error, setError] = useState<string | null>(null);
  const scanningRef = useRef(false);

  const stopCamera = useCallback(() => {
    const video = videoRef.current;
    const stream = video?.srcObject;
    if (stream instanceof MediaStream) {
      for (const track of stream.getTracks()) track.stop();
    }
    if (video) video.srcObject = null;
    scanningRef.current = false;
  }, []);

  useEffect(() => {
    if (!open) {
      stopCamera();
      setError(null);
      return;
    }

    let cancelled = false;
    let raf = 0;

    async function start() {
      const BarcodeDetectorCtor = (
        globalThis as typeof globalThis & {
          BarcodeDetector?: new (opts: { formats: string[] }) => BarcodeDetectorLike;
        }
      ).BarcodeDetector;

      if (!BarcodeDetectorCtor) {
        setError(
          "QR scanning isn't supported in this browser. Enter the six-digit code or paste the pairing link instead.",
        );
        return;
      }

      try {
        const stream = await navigator.mediaDevices.getUserMedia({
          video: { facingMode: { ideal: "environment" } },
          audio: false,
        });
        if (cancelled) {
          for (const track of stream.getTracks()) track.stop();
          return;
        }
        const video = videoRef.current;
        if (!video) return;
        video.srcObject = stream;
        await video.play();

        const detector = new BarcodeDetectorCtor({ formats: ["qr_code"] });
        scanningRef.current = true;

        const tick = async () => {
          if (cancelled || !scanningRef.current || !videoRef.current) return;
          try {
            const codes = await detector.detect(videoRef.current);
            const raw = codes[0]?.rawValue?.trim();
            if (raw) {
              const material = parseBillingBabaPairingPayload(raw);
              if (material?.challengeCode) {
                scanningRef.current = false;
                stopCamera();
                onScanned(raw);
                return;
              }
            }
          } catch {
            // Ignore frame-level detect errors.
          }
          raf = requestAnimationFrame(() => void tick());
        };
        raf = requestAnimationFrame(() => void tick());
      } catch {
        setError(
          "Camera access is required to scan the Billing Baba QR. Allow camera permission or use the six-digit code.",
        );
      }
    }

    void start();

    return () => {
      cancelled = true;
      cancelAnimationFrame(raf);
      stopCamera();
    };
  }, [onScanned, open, stopCamera]);

  if (!open) return null;

  return (
    <div className="modal-backdrop" role="presentation">
      <div
        aria-labelledby="bb-qr-title"
        aria-modal="true"
        className="modal-card integration-qr-modal"
        role="dialog"
      >
        <h2 id="bb-qr-title">Scan Billing Baba QR</h2>
        <p className="muted small">
          Point your camera at the QR shown in Billing Baba desktop.
        </p>
        {error ? (
          <p className="form-error">{error}</p>
        ) : (
          <video
            ref={videoRef}
            autoPlay
            className="integration-qr-video"
            muted
            playsInline
          />
        )}
        <div className="modal-actions">
          <button className="secondary-button" onClick={onClose} type="button">
            Close
          </button>
        </div>
      </div>
    </div>
  );
}
