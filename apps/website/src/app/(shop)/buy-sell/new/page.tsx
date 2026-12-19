import type { Metadata } from 'next';
import { Suspense } from 'react';
import { PostAdView } from '@/components/views/sell';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Post an ad' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <PostAdView />
    </Suspense>
  );
}
