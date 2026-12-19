import type { Metadata } from 'next';
import { Suspense } from 'react';
import View from '@/components/views/explore';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Explore' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <View />
    </Suspense>
  );
}
