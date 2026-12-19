'use client';

import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogTitle } from '@/components/ui/dialog';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { Terms } from './sell';

export function ListingActions({ listingId }: { listingId: string }) {
  const router = useRouter();
  const { requireAuth, signedIn } = useAuth();
  const mine = useSWR<{ isMine?: boolean }>(signedIn ? `/listings/${listingId}` : null).data?.isMine;
  const [rules, setRules] = useState(false);
  const start = () =>
    api<{ id: string }>('/p2p-chats/start', { method: 'POST', body: { listingId } }).then(
      (c) => router.push(`/messages/?c=${c.id}`),
      (e) => toast.error(e.message),
    );
  const chat = () =>
    requireAuth(() =>
      api<{ termsAccepted: boolean }>('/marketplace/me').then(
        (s) => (s.termsAccepted ? start() : setRules(true)),
        (e) => toast.error(e.message),
      ),
    );
  const report = () =>
    requireAuth(() => {
      if (!confirm('Report this ad as fraud or fake?')) return;
      api('/marketplace/reports', { method: 'POST', body: { listingId, reason: 'fake_listing' } }).then(
        () => toast.success('Thank you. We will look at it.'),
        (e) => toast.error(e.message),
      );
    });
  if (mine) return <Button asChild variant="outline" className="w-full"><Link href="/buy-sell/mine/">Manage your ad</Link></Button>;
  return (
    <div className="space-y-2">
      <Button className="w-full" onClick={chat}>Chat with seller</Button>
      <button type="button" className="text-xs text-muted-foreground underline" onClick={report}>Report this ad</button>
      <Dialog open={rules} onOpenChange={setRules}>
        <DialogContent className="sm:max-w-md">
          <DialogTitle className="sr-only">Marketplace rules</DialogTitle>
          <Terms onAccepted={() => { setRules(false); start(); }} />
        </DialogContent>
      </Dialog>
    </div>
  );
}
