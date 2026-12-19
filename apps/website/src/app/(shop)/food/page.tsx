import type { Metadata } from 'next';
import { Suspense } from 'react';
import { NearbyShopsView } from '@/components/views/browse';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Food & restaurants' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <NearbyShopsView title="Restaurants near you" params={{ category: 'restaurant-food' }} art="dining" />
    </Suspense>
  );
}
