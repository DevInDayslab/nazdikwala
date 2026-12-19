import type { Metadata } from 'next';
import { Suspense } from 'react';
import { NearbyShopsView } from '@/components/views/browse';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Services' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <NearbyShopsView title="Services near you" params={{ vendorKind: 'SERVICE_PROVIDER' }} art="service" />
    </Suspense>
  );
}
