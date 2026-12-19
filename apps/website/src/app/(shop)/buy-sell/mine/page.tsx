import type { Metadata } from 'next';
import { Suspense } from 'react';
import { MyAdsView } from '@/components/views/sell';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'My ads' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <MyAdsView />
    </Suspense>
  );
}
