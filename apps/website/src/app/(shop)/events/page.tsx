import type { Metadata } from 'next';
import { Suspense } from 'react';
import { EventsView } from '@/components/views/browse';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Events' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <EventsView />
    </Suspense>
  );
}
