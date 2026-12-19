import type { Metadata } from 'next';
import { Suspense } from 'react';
import View from '@/components/views/messages';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Messages', robots: { index: false } };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <View />
    </Suspense>
  );
}
