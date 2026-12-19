'use client';

import { Button } from '@/components/ui/button';
import { useAuth } from '@/lib/auth';
import { Empty, GridSkeleton } from '../shop/bits';

/** Account pages: everything else stays open to visitors. */
export function LoginGate({ children, title }: { children: React.ReactNode; title: string }) {
  const { ready, signedIn, requireAuth } = useAuth();
  if (!ready) return <GridSkeleton count={3} />;
  if (!signedIn) return <Empty art="saved" title={title} action={<Button onClick={() => requireAuth()}>Log in</Button>} />;
  return children;
}
