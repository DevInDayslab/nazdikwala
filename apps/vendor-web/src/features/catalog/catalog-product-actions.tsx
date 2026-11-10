"use client";

import { useEffect, useId, useRef, useState } from "react";
import { MoreVertical } from "lucide-react";
import Link from "next/link";

type CatalogProductActionsProps = {
  productId: string;
  isAvailable: boolean;
  onToggle: () => void;
  onDelete: () => void;
};

export function CatalogProductActions({
  productId,
  isAvailable,
  onToggle,
  onDelete,
}: CatalogProductActionsProps) {
  const [open, setOpen] = useState(false);
  const menuId = useId();
  const rootRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return;
    const onPointer = (event: MouseEvent) => {
      if (!rootRef.current?.contains(event.target as Node)) {
        setOpen(false);
      }
    };
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") setOpen(false);
    };
    document.addEventListener("mousedown", onPointer);
    document.addEventListener("keydown", onKey);
    return () => {
      document.removeEventListener("mousedown", onPointer);
      document.removeEventListener("keydown", onKey);
    };
  }, [open]);

  function handleDelete() {
    if (
      !window.confirm(
        "Delete this product from your catalog? This cannot be undone.",
      )
    ) {
      return;
    }
    onDelete();
    setOpen(false);
  }

  return (
    <div className="row-actions-menu" ref={rootRef}>
      <button
        aria-controls={menuId}
        aria-expanded={open}
        aria-haspopup="menu"
        aria-label="Product actions"
        className="row-actions-trigger"
        onClick={() => setOpen((value) => !value)}
        type="button"
      >
        <MoreVertical aria-hidden size={18} strokeWidth={1.75} />
      </button>
      {open ? (
        <div className="row-actions-dropdown" id={menuId} role="menu">
          <button
            className="row-actions-item"
            onClick={() => {
              onToggle();
              setOpen(false);
            }}
            role="menuitem"
            type="button"
          >
            {isAvailable ? "Mark unavailable" : "Mark available"}
          </button>
          <Link
            className="row-actions-item"
            href={`/catalog/${productId}`}
            onClick={() => setOpen(false)}
            role="menuitem"
          >
            Edit
          </Link>
          <button
            className="row-actions-item row-actions-item--danger"
            onClick={handleDelete}
            role="menuitem"
            type="button"
          >
            Delete
          </button>
        </div>
      ) : null}
    </div>
  );
}
