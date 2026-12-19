import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { OpenInApp } from '@/components/shop/get-app';
import { Photo } from '@/components/shop/bits';
import { ListingActions } from '@/components/views/listing-actions';
import { mediaUrl } from '@/lib/format';
import { card, loadListing } from '@/lib/shared-link';

type Props = { params: Promise<{ code: string }> };
const price = (l: { isFree: boolean; price: number }) => (l.isFree ? 'Free' : `₹${l.price.toLocaleString('en-IN')}`);

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { code } = await params;
  const ad = await loadListing(code);
  return ad ? card(`/b/${code}`, ad.title, `${price(ad)} • ${ad.locality}`, mediaUrl(ad.images[0])) : { title: 'Ad' };
}

export default async function Page({ params }: Props) {
  const { code } = await params;
  const ad = await loadListing(code);
  if (!ad) notFound();
  return (
    <div className="mx-auto max-w-4xl space-y-4">
      <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
        <div className="no-scrollbar flex snap-x snap-mandatory overflow-x-auto rounded-xl">
          {(ad.images.length ? ad.images : ['']).map((src) => (
            <Photo key={src} src={src} alt={ad.title} className="aspect-square w-full shrink-0 snap-center" sizes="(max-width: 768px) 100vw, 450px" contain />
          ))}
        </div>
        <div className="surface h-fit space-y-3 p-4">
          <p className="text-3xl font-bold">{price(ad)}</p>
          <h1 className="title-page">{ad.title}</h1>
          <p className="text-sm text-muted-foreground">{ad.locality}</p>
          <p className="whitespace-pre-line text-sm">{ad.description}</p>
          <ListingActions listingId={ad.id} />
          <OpenInApp path={`/b/${code}`} />
        </div>
      </div>
    </div>
  );
}
