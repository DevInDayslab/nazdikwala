"use client";

import { RotateCw } from "lucide-react";
import { useCallback, useEffect, useRef, useState } from "react";
import { createPortal } from "react-dom";

import {
  coverFitSize,
  exportCroppedJpeg,
  rotateImageToCanvas,
  type CropTransform,
} from "@/lib/image-crop-export";

export type ImageCropDialogSpec = {
  aspectRatio: number;
  exportWidthPx: number;
  exportHeightPx: number;
  title: string;
  hint: string;
  mask?: "rounded" | "circle" | "rectangle";
};

type ImageCropDialogProps = {
  open: boolean;
  imageSrc: string | null;
  spec: ImageCropDialogSpec;
  busy?: boolean;
  onCancel: () => void;
  onConfirm: (file: File) => void;
};

function clampOffset(
  offsetX: number,
  offsetY: number,
  scale: number,
  imageWidth: number,
  imageHeight: number,
  viewport: { width: number; height: number },
) {
  const fitted = coverFitSize(imageWidth, imageHeight, viewport);
  const displayW = fitted.width * scale;
  const displayH = fitted.height * scale;
  const maxDx = Math.max(0, (displayW - viewport.width) / 2);
  const maxDy = Math.max(0, (displayH - viewport.height) / 2);
  return {
    offsetX: Math.min(Math.max(offsetX, -maxDx), maxDx),
    offsetY: Math.min(Math.max(offsetY, -maxDy), maxDy),
  };
}

export function ImageCropDialog({
  open,
  imageSrc,
  spec,
  busy = false,
  onCancel,
  onConfirm,
}: ImageCropDialogProps) {
  const viewportRef = useRef<HTMLDivElement>(null);
  const [imageSize, setImageSize] = useState<{ width: number; height: number } | null>(
    null,
  );
  const [scale, setScale] = useState(1);
  const [offset, setOffset] = useState({ x: 0, y: 0 });
  const [workingSrc, setWorkingSrc] = useState<string | null>(null);
  const [viewportSize, setViewportSize] = useState({ width: 0, height: 0 });
  const [saving, setSaving] = useState(false);
  const [rotating, setRotating] = useState(false);
  const dragRef = useRef<{ x: number; y: number } | null>(null);
  const workingSrcRef = useRef<string | null>(null);
  const [portalTarget, setPortalTarget] = useState<HTMLElement | null>(null);

  useEffect(() => {
    setPortalTarget(document.body);
  }, []);

  const resetTransforms = useCallback(() => {
    setScale(1);
    setOffset({ x: 0, y: 0 });
  }, []);

  useEffect(() => {
    workingSrcRef.current = workingSrc;
  }, [workingSrc]);

  useEffect(() => {
    if (!open || !imageSrc) {
      setImageSize(null);
      setWorkingSrc(null);
      resetTransforms();
      return;
    }
    setWorkingSrc(imageSrc);
    resetTransforms();
  }, [imageSrc, open, resetTransforms]);

  useEffect(() => {
    if (!workingSrc) {
      setImageSize(null);
      return;
    }
    const image = new Image();
    image.onload = () => {
      setImageSize({ width: image.naturalWidth, height: image.naturalHeight });
    };
    image.src = workingSrc;
  }, [workingSrc]);

  useEffect(() => {
    if (!open) return;
    return () => {
      const working = workingSrcRef.current;
      if (working && working !== imageSrc) URL.revokeObjectURL(working);
    };
  }, [imageSrc, open]);

  useEffect(() => {
    if (!open || !workingSrc) {
      setViewportSize({ width: 0, height: 0 });
      return;
    }
    let observer: ResizeObserver | null = null;
    const syncViewportSize = () => {
      const node = viewportRef.current;
      if (!node) return;
      const rect = node.getBoundingClientRect();
      setViewportSize({ width: rect.width, height: rect.height });
    };
    const frame = requestAnimationFrame(() => {
      syncViewportSize();
      const node = viewportRef.current;
      if (!node) return;
      observer = new ResizeObserver(syncViewportSize);
      observer.observe(node);
    });
    return () => {
      cancelAnimationFrame(frame);
      observer?.disconnect();
    };
  }, [open, workingSrc]);

  useEffect(() => {
    if (!imageSize || viewportSize.width <= 0 || viewportSize.height <= 0) return;
    setOffset((prev) => {
      const next = clampOffset(
        prev.x,
        prev.y,
        scale,
        imageSize.width,
        imageSize.height,
        viewportSize,
      );
      return { x: next.offsetX, y: next.offsetY };
    });
  }, [imageSize, scale, viewportSize]);

  useEffect(() => {
    const node = viewportRef.current;
    if (!open || !node) return;
    const onWheel = (event: WheelEvent) => {
      if (busy || saving) return;
      event.preventDefault();
      const delta = event.deltaY > 0 ? -0.08 : 0.08;
      setScale((value) => Math.min(3, Math.max(1, value + delta)));
    };
    node.addEventListener("wheel", onWheel, { passive: false });
    return () => node.removeEventListener("wheel", onWheel);
  }, [busy, open, saving, viewportSize.height, viewportSize.width, workingSrc]);

  useEffect(() => {
    if (!open) return;
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape" && !busy && !saving) onCancel();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [busy, onCancel, open, saving]);

  if (!open || !imageSrc || !workingSrc || !portalTarget) return null;

  const viewportReady = viewportSize.width > 0 && viewportSize.height > 0;

  const fitted =
    imageSize && viewportReady
      ? coverFitSize(imageSize.width, imageSize.height, viewportSize)
      : null;

  const maskClass =
    spec.mask === "circle"
      ? "image-crop-viewport--circle"
      : spec.mask === "rectangle"
        ? "image-crop-viewport--rectangle"
        : "image-crop-viewport--rounded";

  async function saveCrop() {
    if (!workingSrc || !imageSize || !viewportReady || saving || busy) return;
    setSaving(true);
    try {
      const transform: CropTransform = {
        scale,
        offsetX: offset.x,
        offsetY: offset.y,
        rotationDeg: 0,
      };
      const blob = await exportCroppedJpeg(
        workingSrc,
        viewportSize,
        transform,
        spec.exportWidthPx,
        spec.exportHeightPx,
      );
      const file = new File([blob], "section-photo.jpg", { type: "image/jpeg" });
      onConfirm(file);
    } finally {
      setSaving(false);
    }
  }

  function onPointerDown(event: React.PointerEvent) {
    if (busy || saving) return;
    dragRef.current = { x: event.clientX, y: event.clientY };
    event.currentTarget.setPointerCapture(event.pointerId);
  }

  function onPointerMove(event: React.PointerEvent) {
    if (!dragRef.current || !imageSize || !viewportReady) return;
    const dx = event.clientX - dragRef.current.x;
    const dy = event.clientY - dragRef.current.y;
    dragRef.current = { x: event.clientX, y: event.clientY };
    setOffset((prev) => {
      const next = clampOffset(
        prev.x + dx,
        prev.y + dy,
        scale,
        imageSize.width,
        imageSize.height,
        viewportSize,
      );
      return { x: next.offsetX, y: next.offsetY };
    });
  }

  function endDrag() {
    dragRef.current = null;
  }

  async function rotate() {
    if (busy || saving || rotating || !workingSrc) return;
    setRotating(true);
    try {
      const image = new Image();
      await new Promise<void>((resolve, reject) => {
        image.onload = () => resolve();
        image.onerror = () => reject(new Error("Could not load image"));
        image.src = workingSrc;
      });
      const canvas = rotateImageToCanvas(image, 90);
      const blob = await new Promise<Blob>((resolve, reject) => {
        canvas.toBlob(
          (value) => (value ? resolve(value) : reject(new Error("Rotate failed"))),
          "image/jpeg",
          0.92,
        );
      });
      const next = URL.createObjectURL(blob);
      if (workingSrc !== imageSrc) URL.revokeObjectURL(workingSrc);
      setWorkingSrc(next);
      resetTransforms();
    } finally {
      setRotating(false);
    }
  }

  const displayW = fitted ? fitted.width * scale : 0;
  const displayH = fitted ? fitted.height * scale : 0;
  const imageStyle =
    fitted && viewportSize.width > 0
      ? {
          width: `${displayW}px`,
          height: `${displayH}px`,
          transform: `translate(calc(-50% + ${offset.x}px), calc(-50% + ${offset.y}px))`,
        }
      : undefined;

  return createPortal(
    <div className="modal-backdrop image-crop-backdrop" role="presentation">
      <div
        aria-modal="true"
        className="modal-card image-crop-dialog"
        onClick={(event) => event.stopPropagation()}
        role="dialog"
      >
        <h2>{spec.title}</h2>
        <p className="muted small">{spec.hint}</p>
        <div
          className={`image-crop-viewport ${maskClass}`}
          onPointerCancel={endDrag}
          onPointerDown={onPointerDown}
          onLostPointerCapture={endDrag}
          onPointerMove={onPointerMove}
          onPointerUp={endDrag}
          ref={viewportRef}
          style={{ aspectRatio: String(spec.aspectRatio) }}
        >
          {fitted ? (
            /* eslint-disable-next-line @next/next/no-img-element */
            <img
              alt=""
              className="image-crop-source"
              draggable={false}
              src={workingSrc}
              style={imageStyle}
            />
          ) : (
            <span className="muted small image-crop-viewport-placeholder">Loading…</span>
          )}
        </div>
        <label className="image-crop-zoom">
          <span className="muted small">Zoom</span>
          <input
            disabled={busy || saving}
            max={3}
            min={1}
            onChange={(event) => {
              const next = Number(event.target.value);
              setScale(next);
              if (imageSize && viewportReady) {
                const clamped = clampOffset(
                  offset.x,
                  offset.y,
                  next,
                  imageSize.width,
                  imageSize.height,
                  viewportSize,
                );
                setOffset({ x: clamped.offsetX, y: clamped.offsetY });
              }
            }}
            step={0.01}
            type="range"
            value={scale}
          />
        </label>
        <div className="image-crop-toolbar">
          <button
            className="secondary-button small"
            disabled={busy || saving || rotating}
            onClick={() => void rotate()}
            type="button"
          >
            <RotateCw aria-hidden size={14} />
            Rotate
          </button>
        </div>
        <div className="modal-actions confirm-dialog-actions">
          <button
            className="primary-button"
            disabled={busy || saving || !imageSize}
            onClick={() => void saveCrop()}
            type="button"
          >
            {saving ? "Saving…" : "Save crop"}
          </button>
          <button
            className="secondary-button"
            disabled={busy || saving}
            onClick={onCancel}
            type="button"
          >
            Cancel
          </button>
        </div>
      </div>
    </div>,
    portalTarget,
  );
}
