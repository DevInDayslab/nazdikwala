import type { Metadata } from 'next';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { GetApp, OpenInApp } from '@/components/shop/get-app';
import { Photo } from '@/components/shop/bits';
import { mediaUrl } from '@/lib/format';
import { isUuid, serverGet } from '@/lib/server-api';
import { card } from '@/lib/shared-link';

type Post = { caption: string | null; imageUrls: string[]; vendor?: { id?: string; name?: string } };
type Props = { params: Promise<{ id: string }> };
const load = (id: string) => (isUuid(id) ? serverGet<Post>(`/posts/${id}`) : null);

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { id } = await params;
  const post = await load(id);
  if (!post) return { title: 'Post' };
  const shop = post.vendor?.name ?? 'a shop';
  const caption = (post.caption ?? '').trim().replace(/\s+/g, ' ').slice(0, 140);
  return card(`/posts/${id}`, `${shop} on Gloxal`, caption || `A new post from ${shop}`, mediaUrl(post.imageUrls?.[0]));
}

export default async function Page({ params }: Props) {
  const { id } = await params;
  const post = await load(id);
  if (!post) notFound();
  return (
    <div className="mx-auto max-w-xl space-y-4">
      <article className="surface overflow-hidden">
        <div className="no-scrollbar flex snap-x snap-mandatory overflow-x-auto">
          {post.imageUrls.map((src) => (
            <Photo key={src} src={src} alt="" className="aspect-square w-full shrink-0 snap-center" sizes="(max-width: 640px) 100vw, 576px" contain />
          ))}
        </div>
        <div className="space-y-2 p-4">
          {post.vendor?.id && <Link href={`/shops/${post.vendor.id}/`} className="font-semibold">{post.vendor.name}</Link>}
          <p className="whitespace-pre-line text-sm">{post.caption}</p>
          <OpenInApp path={`/posts/${id}`} />
        </div>
      </article>
      <GetApp />
    </div>
  );
}
