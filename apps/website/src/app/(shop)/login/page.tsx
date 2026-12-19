import type { Metadata } from 'next';
import { Suspense } from 'react';
import View from '@/components/views/login-page';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Log in', robots: { index: false } };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <View />
    </Suspense>
  );
}
