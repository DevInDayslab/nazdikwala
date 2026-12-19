'use client';

/* Shop posts and stories: what is new nearby. */
import { Heart } from 'lucide-react';
import Link from 'next/link';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Dialog, DialogContent, DialogTitle } from '@/components/ui/dialog';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { mediaUrl, shortDate } from '@/lib/format';
import { useNear } from '@/lib/near';
import { cn } from '@/lib/utils';
import { Empty, ErrorState, GridSkeleton, Photo } from '../shop/bits';

export type Post = { id: string; caption: string | null; imageUrls: string[]; likeCount: number; liked: boolean; createdAt: string; vendor: { id: string; name: string; imageUrl: string | null } };
type Story = { id: string; type: string; imageUrl?: string | null; videoUrl?: string | null; text?: string | null; bgColor?: string | null };
type Ring = { vendorId: string; vendorName: string; imageUrl: string | null; stories: Story[] };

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
  const [open, setOpen] = useState<{ ring: Ring; index: number } | null>(null);
  if (!data?.data.length) return null;
  const story = open?.ring.stories[open.index];
  const next = () => open && setOpen(open.index + 1 < open.ring.stories.length ? { ...open, index: open.index + 1 } : null);
  return (
    <>
      <div className="no-scrollbar flex gap-4 overflow-x-auto">
        {data.data.map((ring) => (
          <button key={ring.vendorId} type="button" onClick={() => setOpen({ ring, index: 0 })} className="flex w-20 shrink-0 flex-col items-center gap-1">
            <span className="rounded-full border-2 border-brand p-0.5"><Photo src={ring.imageUrl} alt="" className="size-16 rounded-full" sizes="64px" /></span>
            <span className="w-full truncate text-xs">{ring.vendorName}</span>
          </button>
        ))}
      </div>
      <Dialog open={Boolean(open)} onOpenChange={(v) => !v && setOpen(null)}>
        <DialogContent className="gap-0 overflow-hidden p-0 sm:max-w-sm">
          <DialogTitle className="p-3 pr-10 text-sm">{open?.ring.vendorName}</DialogTitle>
          {story && (
            <div onClick={next} className="relative flex aspect-[9/16] max-h-[75dvh] cursor-pointer items-center justify-center bg-primary text-white" style={story.bgColor ? { background: story.bgColor } : undefined}>
              {story.type === 'video' ? (
                <video key={story.id} src={mediaUrl(story.videoUrl) ?? undefined} autoPlay playsInline controls onEnded={next} className="size-full object-contain" />
              ) : story.imageUrl ? (
                <Photo src={story.imageUrl} alt="" className="size-full bg-transparent" sizes="384px" contain />
              ) : null}
              {story.text && <p className="absolute inset-x-4 bottom-8 text-center text-lg font-semibold drop-shadow">{story.text}</p>}
            </div>
          )}
        </DialogContent>
      </Dialog>
    </>
  );
}

export default function ExploreView() {
  const { data, error, mutate } = useNear<{ data: Post[] }>('/posts');
  const anywhere = useSWR<{ data: Post[] }>('/posts');
  const posts = (data ?? anywhere.data)?.data;
  return (
    <div className="space-y-5">
      <h1 className="title-page">Explore</h1>
      <Stories />
      {!posts ? (
        error ? <ErrorState message={error.message} retry={() => mutate()} /> : <GridSkeleton />
      ) : !posts.length ? (
        <Empty art="inbox" title="No posts yet" text="Shops near you will show what’s new here." />
      ) : (
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">{posts.map((p) => <PostCard key={p.id} post={p} />)}</div>
      )}
    </div>
  );
}
