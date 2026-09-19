"use client";

import { useEffect, useRef } from "react";

export function AdminDialog({
  open,
  title,
  onClose,
  children,
  footer,
}: {
  open: boolean;
  title: string;
  onClose: () => void;
  children: React.ReactNode;
  footer?: React.ReactNode;
}) {
  const ref = useRef<HTMLDialogElement>(null);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (open && !el.open) el.showModal();
    if (!open && el.open) el.close();
    return () => {
      if (el.open) el.close();
    };
  }, [open]);

  return (
    <dialog
      className="admin-dialog"
      onCancel={(event) => {
        event.preventDefault();
        onClose();
      }}
      onClick={(event) => {
        if (event.target === event.currentTarget) onClose();
      }}
      ref={ref}
    >
      <div className="admin-dialog-card">
        <header className="admin-dialog-header">
          <h2>{title}</h2>
          <button
            aria-label="Close"
            className="secondary-button small"
            onClick={onClose}
            type="button"
          >
            Close
          </button>
        </header>
        <div className="admin-dialog-body">{children}</div>
        {footer ? <footer className="admin-dialog-footer">{footer}</footer> : null}
      </div>
    </dialog>
  );
}
