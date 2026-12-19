import type { Metadata } from 'next';
import { Suspense } from 'react';
import View from '@/components/views/find';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Quick find' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <View />
    </Suspense>
  );
}
