import { Suspense } from "react";

import { AdminShell } from "@/components/admin/admin-shell";
import { LoadingState } from "@/components/admin/ui";

export default function Layout({ children }: { children: React.ReactNode }) {
  return (
    <Suspense fallback={<LoadingState variant="dashboard" />}>
      <AdminShell>{children}</AdminShell>
    </Suspense>
  );
}
