import type { Metadata } from 'next';
import { Suspense } from 'react';
import { BuySellView } from '@/components/views/browse';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Buy & Sell' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <BuySellView />
    </Suspense>
  );
}
