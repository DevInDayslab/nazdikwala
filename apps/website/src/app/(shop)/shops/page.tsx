import type { Metadata } from 'next';
import { Suspense } from 'react';
import View from '@/components/views/shops';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Shops near you' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <View />
    </Suspense>
  );
}
