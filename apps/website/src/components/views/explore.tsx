'use client';

/* Shop posts and stories: what is new nearby. */
import { Heart } from 'lucide-react';
import Link from 'next/link';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { shortDate } from '@/lib/format';
import { useNear } from '@/lib/near';
import { cn } from '@/lib/utils';
import { RadiusBar } from '../shop/premium';
import { Empty, ErrorState, GridSkeleton, Photo } from '../shop/bits';
import { type Ring, StoryViewer } from '../shop/story-viewer';

export type Post = { id: string; caption: string | null; imageUrls: string[]; likeCount: number; liked: boolean; createdAt: string; vendor: { id: string; name: string; imageUrl: string | null } };

export function PostCard({ post, onChange }: { post: Post; onChange?: () => void }) {
  const { requireAuth } = useAuth();
  const [liked, setLiked] = useState<boolean | null>(null);
  const on = liked ?? post.liked;
  const count = post.likeCount + (on === post.liked ? 0 : on ? 1 : -1);
  const toggle = () =>
    requireAuth(() => {
      setLiked(!on);
      api(`/posts/${post.id}/like`, { method: on ? 'DELETE' : 'PUT' }).then(onChange, (e) => { setLiked(on); toast.error(e.message); });
    });
  return (
    <article className="surface overflow-hidden">
      <Link href={`/shops/${post.vendor.id}/`} className="flex items-center gap-2 p-3">
        <Photo src={post.vendor.imageUrl} alt="" className="size-9 rounded-full" sizes="36px" />
        <span className="min-w-0">
          <span className="block truncate text-sm font-semibold">{post.vendor.name}</span>
          <span className="block text-xs text-muted-foreground">{shortDate(post.createdAt)}</span>
        </span>
      </Link>
      <div className="no-scrollbar flex snap-x snap-mandatory overflow-x-auto">
        {post.imageUrls.map((src) => <Photo key={src} src={src} alt="" className="aspect-square w-full shrink-0 snap-center" sizes="(max-width: 640px) 100vw, 420px" />)}
      </div>
      <div className="space-y-1 p-3">
        <button type="button" aria-pressed={on} onClick={toggle} className="flex items-center gap-1.5 text-sm font-medium">
          <Heart className={cn('size-5', on && 'fill-destructive text-destructive')} /> {count}
        </button>
        {post.caption && <p className="line-clamp-3 text-sm">{post.caption}</p>}
      </div>
    </article>
  );
}

function Stories() {
  const { data } = useNear<{ data: Ring[] }>('/stories');
  // The list as it was on opening, so a refresh cannot shift what is playing.
  const [open, setOpen] = useState<{ rings: Ring[]; start: number } | null>(null);
  if (!data?.data.length) return null;
  const rings = data.data.filter((r) => r.stories.length);
  return (
    <>
      <div className="no-scrollbar flex gap-4 overflow-x-auto">
        {rings.map((ring, i) => (
          <button key={ring.vendorId} type="button" onClick={() => setOpen({ rings, start: i })} className="flex w-20 shrink-0 flex-col items-center gap-1">
            <span className="rounded-full border-2 border-brand p-0.5"><Photo src={ring.imageUrl} alt="" className="size-16 rounded-full" sizes="64px" /></span>
            <span className="w-full truncate text-xs">{ring.vendorName}</span>
          </button>
        ))}
      </div>
      {open && <StoryViewer rings={open.rings} start={open.start} onClose={() => setOpen(null)} />}
    </>
  );
}

export default function ExploreView() {
  const { data, error, mutate, radius } = useNear<{ data: Post[] }>('/posts');
  const anywhere = useSWR<{ data: Post[] }>('/posts');
  const posts = (data ?? anywhere.data)?.data;
  return (
    <div className="space-y-5">
      <h1 className="title-page">Explore</h1>
      <RadiusBar />
      <Stories />
      {!posts ? (
        error ? <ErrorState message={error.message} retry={() => mutate()} /> : <GridSkeleton />
      ) : !posts.length ? (
        <Empty art="inbox" title="No posts yet" text={`No shop within ${radius / 1000} km has posted. Try another location to see more.`} />
      ) : (
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">{posts.map((p) => <PostCard key={p.id} post={p} />)}</div>
      )}
    </div>
  );
}
