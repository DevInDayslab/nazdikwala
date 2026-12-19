import type { Metadata } from 'next';
import { Suspense } from 'react';
import { JobsView } from '@/components/views/browse';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Jobs near you' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <JobsView />
    </Suspense>
  );
}
