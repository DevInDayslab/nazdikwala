import type { Metadata } from 'next';
import { Suspense } from 'react';
import { PremiumView } from '@/components/views/money';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Premium' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <PremiumView />
    </Suspense>
  );
}
