"use client";

import { ImageIcon } from "lucide-react";
import { useEffect, useId, useRef, useState } from "react";

import { ImageCropDialog } from "@/components/vendor/image-crop-dialog";
import { CATALOG_SECTION_CROP } from "@/features/catalog/catalog-section-crop-spec";

export type CatalogAddSectionPayload = {
  name: string;
  imageFile: File | null;
};

type CatalogAddSectionDialogProps = {
  open: boolean;
  elevated?: boolean;
  onCancel: () => void;
  onSubmit: (payload: CatalogAddSectionPayload) => void;
};

export function CatalogAddSectionDialog({
  open,
  elevated = false,
  onCancel,
  onSubmit,
}: CatalogAddSectionDialogProps) {
  const titleId = useId();
  const fieldId = useId();
  const inputRef = useRef<HTMLInputElement>(null);
  const fileRef = useRef<HTMLInputElement>(null);
  const [name, setName] = useState("");
  const [previewUrl, setPreviewUrl] = useState<string | null>(null);
  const [imageFile, setImageFile] = useState<File | null>(null);
  const [cropSrc, setCropSrc] = useState<string | null>(null);

  useEffect(() => {
    if (!open) {
      setName("");
      setImageFile(null);
      setPreviewUrl((current) => {
        if (current) URL.revokeObjectURL(current);
        return null;
      });
      setCropSrc((current) => {
        if (current) URL.revokeObjectURL(current);
        return null;
      });
      return;
    }
    const frame = requestAnimationFrame(() => inputRef.current?.focus());
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") onCancel();
    };
    window.addEventListener("keydown", onKey);
    return () => {
      cancelAnimationFrame(frame);
      window.removeEventListener("keydown", onKey);
    };
  }, [onCancel, open]);

  if (!open) return null;

  function pickImage(file: File | null) {
    if (!file) return;
    setCropSrc((current) => {
      if (current) URL.revokeObjectURL(current);
      return URL.createObjectURL(file);
    });
  }

  function applyCropped(file: File) {
    if (previewUrl) URL.revokeObjectURL(previewUrl);
    setCropSrc((current) => {
      if (current) URL.revokeObjectURL(current);
      return null;
    });
    setImageFile(file);
    setPreviewUrl(URL.createObjectURL(file));
  }

  function cancelCrop() {
    setCropSrc((current) => {
      if (current) URL.revokeObjectURL(current);
      return null;
    });
  }

  function submit() {
    const trimmed = name.trim();
    if (!trimmed) return;
    onSubmit({ name: trimmed, imageFile });
  }

  return (
    <>
      <ImageCropDialog
        imageSrc={cropSrc}
        onCancel={cancelCrop}
        onConfirm={applyCropped}
        open={Boolean(cropSrc)}
        spec={CATALOG_SECTION_CROP}
      />
    <div
      className={elevated ? "modal-backdrop modal-backdrop-elevated" : "modal-backdrop"}
      onClick={onCancel}
      role="presentation"
    >
      <div
        aria-labelledby={titleId}
        aria-modal="true"
        className="modal-card confirm-dialog"
        onClick={(event) => event.stopPropagation()}
        role="dialog"
      >
        <h2 id={titleId}>New section</h2>
        <button
          aria-label="Upload section photo"
          className="catalog-section-dialog-photo"
          onClick={() => fileRef.current?.click()}
          type="button"
        >
          <input
            accept="image/*"
            className="visually-hidden"
            onChange={(event) => pickImage(event.target.files?.[0] ?? null)}
            ref={fileRef}
            type="file"
          />
          {previewUrl ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img alt="" className="catalog-section-dialog-photo-img" src={previewUrl} />
          ) : (
            <span className="catalog-section-dialog-photo-placeholder">
              <ImageIcon aria-hidden size={28} strokeWidth={1.5} />
              <span>Section photo (optional)</span>
            </span>
          )}
        </button>
        <div className="field">
          <label className="sr-only" htmlFor={fieldId}>
            Section name
          </label>
          <input
            autoComplete="off"
            id={fieldId}
            onChange={(event) => setName(event.target.value)}
            onKeyDown={(event) => {
              if (event.key === "Enter") {
                event.preventDefault();
                submit();
              }
            }}
            placeholder="e.g. Beverages"
            ref={inputRef}
            type="text"
            value={name}
          />
        </div>
        <div className="modal-actions confirm-dialog-actions">
          <button
            className="primary-button"
            disabled={!name.trim()}
            onClick={submit}
            type="button"
          >
            Add
          </button>
          <button
            className="secondary-button"
            onClick={onCancel}
            type="button"
          >
            Cancel
          </button>
        </div>
      </div>
    </div>
    </>
  );
}
