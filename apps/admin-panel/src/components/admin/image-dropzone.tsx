"use client";

import { useRef, useState } from "react";

import { resolveMediaUrl } from "@/lib/api-client";

const ACCEPT = "image/jpeg,image/png,image/webp,image/heic,image/heif";
const MAX_BYTES = 8 * 1024 * 1024;

export function ImageDropzone({
  url,
  busy,
  disabled,
  onFile,
  onClear,
}: {
  url?: string | null;
  busy?: boolean;
  disabled?: boolean;
  onFile: (file: File) => void;
  onClear?: () => void;
}) {
  const inputRef = useRef<HTMLInputElement>(null);
  const [over, setOver] = useState(false);
  const [reject, setReject] = useState<string | null>(null);
  const preview = resolveMediaUrl(url ?? null);

  function take(file: File | undefined) {
    setReject(null);
    if (!file) return;
    if (!file.type.startsWith("image/")) {
      setReject("Choose an image file.");
      return;
    }
    if (file.size > MAX_BYTES) {
      setReject("Image must be 8MB or smaller.");
      return;
    }
    onFile(file);
  }

  return (
    <div className="image-dropzone-wrap">
      <button
        className={`image-dropzone${over ? " is-over" : ""}${preview ? " has-image" : ""}`}
        disabled={busy || disabled}
        onClick={() => inputRef.current?.click()}
        onDragLeave={() => setOver(false)}
        onDragOver={(event) => {
          event.preventDefault();
          setOver(true);
        }}
        onDrop={(event) => {
          event.preventDefault();
          setOver(false);
          take(event.dataTransfer.files?.[0]);
        }}
        type="button"
      >
        {preview ? (
          // eslint-disable-next-line @next/next/no-img-element
          <img alt="" src={preview} />
        ) : (
          <span className="muted">
            {busy ? "Uploading…" : "Drop an image here, or click to choose"}
          </span>
        )}
      </button>
      {preview ? (
        <p className="muted small">Drop a new photo to replace, or click the image</p>
      ) : null}
      {preview && onClear ? (
        <button
          className="secondary-button small"
          disabled={busy}
          onClick={onClear}
          type="button"
        >
          Remove photo
        </button>
      ) : null}
      {reject ? <p className="form-error">{reject}</p> : null}
      <input
        accept={ACCEPT}
        className="visually-hidden"
        onChange={(event) => {
          const file = event.target.files?.[0];
          event.target.value = "";
          take(file);
        }}
        ref={inputRef}
        type="file"
      />
    </div>
  );
}
