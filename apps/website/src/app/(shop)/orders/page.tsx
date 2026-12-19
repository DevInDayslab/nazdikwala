import type { Metadata } from 'next';
import { Suspense } from 'react';
import View from '@/components/views/orders';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'My orders', robots: { index: false } };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <View />
    </Suspense>
  );
}
