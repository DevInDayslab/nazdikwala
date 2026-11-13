"use client";

import { CatalogForm } from "@/features/catalog/catalog-form";

type CatalogAddItemDialogProps = {
  open: boolean;
  onClose: () => void;
  onCreated?: () => void;
  onSectionsChanged?: () => void;
};

export function CatalogAddItemDialog({
  open,
  onClose,
  onCreated,
  onSectionsChanged,
}: CatalogAddItemDialogProps) {
  if (!open) return null;

  return (
    <CatalogForm
      mode="create"
      onClose={onClose}
      onSaved={onCreated}
      onSectionsChanged={onSectionsChanged}
      variant="dialog"
    />
  );
}
