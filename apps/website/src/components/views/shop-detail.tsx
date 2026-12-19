'use client';

import { BadgePercent, Clock, EllipsisVertical, Flag, Hash, MapPin, MessageSquare, Navigation, Phone, QrCode, Share2 } from 'lucide-react';
import { useRouter } from 'next/navigation';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogTitle } from '@/components/ui/dialog';
import { DropdownMenu, DropdownMenuContent, DropdownMenuItem, DropdownMenuTrigger } from '@/components/ui/dropdown-menu';
import { Textarea } from '@/components/ui/textarea';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { shortDate } from '@/lib/format';
import { useLocation } from '@/lib/location';
import { distanceLabel } from '@/lib/near';
import type { Product, Section, Service, ShopDetail } from '@/lib/types';
import { CardGrid, Chip, Empty, ErrorState, GridSkeleton, Photo, Rating, Verified } from '../shop/bits';
import { FavoriteButton, ProductCard } from '../shop/cards';
import { Gallery } from '../shop/gallery';
import { OpenInApp } from '../shop/get-app';
import { shareLink, shopLink, ShopQrDialog } from '../shop/shop-qr';
import { PostCard, type Post } from './explore';
import { ServiceList } from './service-list';
import { BookTable } from './table-booking';

type Review = { id: string; rating: number; comment: string | null; createdAt: string; customerName?: string; reply?: string | null };
type Reviews = { summary: { average: number; count: number; breakdown: Record<string, number> }; data: Review[] };

const days = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

function WhatsAppIcon() {
  return (
    <svg aria-hidden viewBox="0 0 24 24" fill="#25d366" className="size-5">
      <path d="M12.04 2a9.94 9.94 0 0 0-8.5 15.08L2 22l5.05-1.5A9.95 9.95 0 1 0 12.04 2Zm0 18.1a8.2 8.2 0 0 1-4.18-1.15l-.3-.18-3 .9.9-2.92-.2-.3a8.18 8.18 0 1 1 6.78 3.65Zm4.5-6.13c-.25-.12-1.46-.72-1.69-.8-.22-.09-.39-.13-.55.12-.16.25-.63.8-.78.97-.14.16-.29.18-.53.06-.25-.12-1.04-.38-1.98-1.22a7.4 7.4 0 0 1-1.37-1.7c-.14-.25-.01-.38.11-.5.11-.11.25-.29.37-.43.12-.15.16-.25.25-.42.08-.16.04-.31-.02-.43-.06-.12-.55-1.34-.76-1.83-.2-.48-.4-.41-.55-.42h-.47c-.16 0-.43.06-.65.31-.23.25-.86.84-.86 2.05s.88 2.38 1 2.54c.13.17 1.73 2.64 4.2 3.7.58.26 1.04.41 1.4.52.59.19 1.12.16 1.54.1.47-.07 1.46-.6 1.66-1.18.21-.58.21-1.07.15-1.18-.06-.1-.23-.16-.47-.28Z" />
    </svg>
  );
}

export async function startChat(vendorId: string) {
  return api<{ id: string }>('/conversations', { method: 'POST', body: { vendorId } });
}

const REASONS = [['fraud', 'Fraud'], ['fake_listing', 'Fake listing'], ['poor_service', 'Poor service'], ['wrong_items', 'Wrong items'], ['harassment', 'Harassment'], ['other', 'Other']] as const;

function ReportShop({ shopId, name, open, onClose }: { shopId: string; name: string; open: boolean; onClose: () => void }) {
  const [reason, setReason] = useState('');
  const [details, setDetails] = useState('');
  const [busy, setBusy] = useState(false);
  const send = async (e: React.FormEvent) => {
    e.preventDefault();
    setBusy(true);
    try {
      await api('/reports', { method: 'POST', body: { vendorId: shopId, reason, ...(details.trim() && { details: details.trim() }) } });
      toast.success('Report submitted. Our team will review it.');
      onClose();
    } catch (err) {
      toast.error((err as Error).message);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Dialog open={open} onOpenChange={(next) => !next && onClose()}>
      <DialogContent className="max-h-[90dvh] overflow-y-auto sm:max-w-sm">
        <DialogTitle>Report {name}</DialogTitle>
        <DialogDescription>Tell us if this listing looks fraudulent or fake. Reports are reviewed by the team.</DialogDescription>
        <form onSubmit={send} className="space-y-3">
          <div className="grid grid-cols-2 gap-2">
            {REASONS.map(([value, text]) => (
              <Chip key={value} active={reason === value} onClick={() => setReason(value)}>{text}</Chip>
            ))}
          </div>
          <Textarea aria-label="Additional details" placeholder="Additional details (optional)" maxLength={500} value={details} onChange={(e) => setDetails(e.target.value)} />
          <Button type="submit" className="h-11 w-full" disabled={!reason || busy}>Submit</Button>
        </form>
      </DialogContent>
    </Dialog>
  );
}

export default function ShopDetailView({ id, initial, path }: { id: string; initial?: ShopDetail; path: string }) {
  const router = useRouter();
  const { place } = useLocation();
  const { requireAuth } = useAuth();
  const [section, setSection] = useState('');
  const [qr, setQr] = useState(false);
  const [info, setInfo] = useState(false);
  const [report, setReport] = useState(false);
  const shop = useSWR<ShopDetail>(`/vendors/${id}`, { fallbackData: initial });
  const store = useSWR<{ sections: Section[] }>(`/vendors/${id}/storefront`);
  const catalogue = useSWR<{ sections: { id: string; name: string; products: Product[] }[]; unsectionedProducts?: Product[]; products?: Product[] }>(`/vendors/${id}/catalogue?limit=50`);
  const services = useSWR<{ services: Service[] }>(`/vendors/${id}/services`);
  const posts = useSWR<{ data: Post[] }>(`/vendors/${id}/posts`);
  const reviews = useSWR<Reviews>(`/vendors/${id}/reviews`);

  const s = shop.data;
  if (!s) return shop.error ? <ErrorState message={shop.error.message} retry={() => shop.mutate()} /> : <GridSkeleton />;

  const products =
    catalogue.data?.products ??
    [...(catalogue.data?.sections ?? []).flatMap((x) => x.products ?? []), ...(catalogue.data?.unsectionedProducts ?? [])];
  const shown = section ? products.filter((p) => p.catalogSectionId === section) : products;
  const sections = (store.data?.sections ?? []).filter((x) => products.some((p) => p.catalogSectionId === x.id));
  const serviceList = services.data?.services ?? [];
  const distance = distanceLabel(place, s.latitude, s.longitude);
  const address = [s.address ?? s.locality, s.city].filter(Boolean).join(', ');
  const directions = s.latitude != null ? `https://www.google.com/maps/dir/?api=1&destination=${s.latitude},${s.longitude}` : null;
  const hasServices = serviceList.length > 0;

  const chat = () =>
    requireAuth(() =>
      startChat(s.id)
        .then((c) => router.push(`/messages/?c=${c.id}`))
        .catch((e) => toast.error(e.message)),
    );
  const link = shopLink(s.id, s.nazdikwalaId);
  const share = () => shareLink(s.name, link);
  const covers = [...(s.coverMedia ?? []).filter((m) => !m.type?.toLowerCase().includes('video')).map((m) => m.url), s.coverImageUrl, s.imageUrl]
    .filter((x, i, all): x is string => Boolean(x) && all.indexOf(x) === i);
  const photos = covers.length > 1 ? covers.filter((x) => x !== s.imageUrl) : covers;
  const round = 'flex size-9 items-center justify-center rounded-full bg-white/95 text-primary shadow-sm';
  const tile = 'flex min-w-0 flex-col items-center gap-1 rounded-xl border bg-card px-1 py-3 text-[11px] sm:text-xs font-semibold text-primary hover:border-primary/40';
  const tiles = [
    { label: 'Chat', icon: MessageSquare, run: chat },
    s.phone ? { label: 'Call', icon: Phone, href: `tel:${s.phone}` } : null,
    directions ? { label: 'Directions', icon: Navigation, href: directions } : null,
    { label: 'QR', icon: QrCode, run: () => setQr(true) },
    { label: 'Share', icon: Share2, run: share },
  ].filter((t) => t !== null);
  const summary = reviews.data?.summary;

  return (
    <div className="space-y-4">
      <div className="surface overflow-hidden">
        <div className="relative">
          <Gallery images={photos} alt={s.name} className="aspect-[16/9] w-full sm:aspect-[5/2] lg:aspect-[7/2]" sizes="(max-width: 1280px) 100vw, 1280px" />
          <div className="absolute right-3 top-3 flex gap-2">
            <button type="button" aria-label="Shop QR" onClick={() => setQr(true)} className={round}><QrCode className="size-4" /></button>
            <FavoriteButton shopId={s.id} />
            <DropdownMenu>
              <DropdownMenuTrigger aria-label="More options" className={round}><EllipsisVertical className="size-4" /></DropdownMenuTrigger>
              <DropdownMenuContent align="end" className="w-52">
                <DropdownMenuItem onSelect={share}><Share2 /> Share shop</DropdownMenuItem>
                <DropdownMenuItem onSelect={() => setQr(true)}><QrCode /> Shop QR</DropdownMenuItem>
                {directions && <DropdownMenuItem asChild><a href={directions} target="_blank" rel="noopener noreferrer"><Navigation /> Directions</a></DropdownMenuItem>}
                {s.phone && <DropdownMenuItem asChild><a href={`tel:${s.phone}`}><Phone /> Call shop</a></DropdownMenuItem>}
                <DropdownMenuItem onSelect={() => setInfo(true)}><Clock /> Hours &amp; shop ID</DropdownMenuItem>
                <DropdownMenuItem onSelect={() => requireAuth(() => setReport(true))}><Flag /> Report issue</DropdownMenuItem>
              </DropdownMenuContent>
            </DropdownMenu>
          </div>
        </div>
        <div className="space-y-4 p-4 sm:p-5">
          <div className="flex gap-3 sm:gap-4">
            <Photo src={s.imageUrl} alt={`${s.name} logo`} className="size-16 shrink-0 rounded-xl border sm:size-24" sizes="96px" />
            <div className="min-w-0 flex-1 space-y-1">
              <div className="flex flex-wrap items-center gap-2">
                <h1 className="title-page break-words">{s.name}</h1>
                {s.isVerified && <Verified />}
              </div>
              <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-sm text-muted-foreground">
                <Rating value={s.rating} count={s.reviewCount} />
                {distance && <span className="inline-flex items-center gap-1"><MapPin className="size-4" />{distance}</span>}
                <span className={s.isOpen ? 'font-medium text-success' : 'font-medium text-destructive'}>
                  {s.isOpen ? `Open${s.openTill ? ` till ${s.openTill}` : ''}` : `Closed${s.opensAt ? ` • opens ${s.opensAt}` : ''}`}
                </span>
              </div>
              {address && <p className="truncate text-xs text-muted-foreground">{address}</p>}
            </div>
          </div>
          <div className="grid grid-flow-col auto-cols-fr gap-2 sm:flex sm:flex-wrap [&>*]:sm:w-28">
            {tiles.map((t) =>
              'href' in t ? (
                <a key={t.label} href={t.href} target={t.href?.startsWith('http') ? '_blank' : undefined} rel="noopener noreferrer" className={tile}><t.icon aria-hidden className="size-5 text-brand" />{t.label}</a>
              ) : (
                <button key={t.label} type="button" onClick={t.run} className={tile}><t.icon aria-hidden className="size-5 text-brand" />{t.label}</button>
              ),
            )}
          </div>
          {s.supportsBooking && s.vendorKind === 'SHOP' && <BookTable shopId={s.id} name={s.name} />}
          <OpenInApp path={path} />
        </div>
      </div>

      {s.offer && (
        <p className="flex items-center gap-3 rounded-2xl border border-brand/30 bg-warning-bg p-4 text-sm font-semibold"><BadgePercent aria-hidden className="size-5 shrink-0 text-brand" />{s.offer}</p>
      )}

      <div className="grid grid-cols-1 gap-4 lg:grid-cols-[1fr_320px]">
        <Tabs key={hasServices && !products.length ? 'services' : 'products'} defaultValue={hasServices && !products.length ? 'services' : 'products'} className="min-w-0">
          <TabsList variant="line" className="no-scrollbar mb-2 w-full justify-start gap-2 overflow-x-auto overflow-y-hidden rounded-xl border bg-card px-2 group-data-[orientation=horizontal]/tabs:h-12 [&>button]:flex-none [&>button]:px-4 [&>button]:after:bg-primary group-data-[orientation=horizontal]/tabs:[&>button]:after:bottom-[-5px] [&>button[data-state=active]]:text-primary">
            <TabsTrigger value="products">Products</TabsTrigger>
            {hasServices && <TabsTrigger value="services">Services</TabsTrigger>}
            {posts.data?.data.length ? <TabsTrigger value="posts">Posts</TabsTrigger> : null}
            <TabsTrigger value="reviews">Reviews</TabsTrigger>
            <TabsTrigger value="about">About</TabsTrigger>
          </TabsList>
          <TabsContent value="products" className="space-y-3">
            {sections.length > 1 && (
              <div className="no-scrollbar flex gap-2 overflow-x-auto">
                <Chip active={!section} onClick={() => setSection('')}>All</Chip>
                {sections.map((x) => <Chip key={x.id} active={section === x.id} onClick={() => setSection(x.id)}>{x.name}</Chip>)}
              </div>
            )}
            {!catalogue.data && !catalogue.error ? (
              <GridSkeleton />
            ) : catalogue.error && !catalogue.data ? (
              <ErrorState message={catalogue.error.message} retry={() => catalogue.mutate()} />
            ) : !shown.length ? (
              <Empty art="service" title="No products listed yet" text="Call or chat with the shop to ask what they have." />
            ) : (
              <CardGrid>{shown.map((p) => <ProductCard key={p.id} product={p} shop={{ id: s.id, name: s.name }} />)}</CardGrid>
            )}
          </TabsContent>
          {hasServices && (
            <TabsContent value="services"><ServiceList services={serviceList} /></TabsContent>
          )}
          <TabsContent value="posts" className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            {posts.data?.data.map((post) => <PostCard key={post.id} post={post} />)}
          </TabsContent>
          <TabsContent value="reviews" className="space-y-3">
            {summary && summary.count > 0 && (
              <div className="surface flex items-center gap-5 p-4">
                <div className="text-center">
                  <p className="text-4xl font-bold text-primary">{summary.average.toFixed(1)}</p>
                  <p className="text-xs text-muted-foreground">{summary.count} ratings</p>
                </div>
                <div className="flex-1 space-y-1">
                  {[5, 4, 3, 2, 1].map((star) => (
                    <div key={star} className="flex items-center gap-2 text-xs">
                      <span className="w-3 text-muted-foreground">{star}</span>
                      <span className="h-1.5 flex-1 overflow-hidden rounded-full bg-muted"><span className="block h-full bg-brand" style={{ width: `${((summary.breakdown?.[star] ?? 0) / summary.count) * 100}%` }} /></span>
                    </div>
                  ))}
                </div>
              </div>
            )}
            <p className="text-xs text-muted-foreground">Only customers with a completed order can rate.</p>
            {reviews.data?.data.length ? (
              reviews.data.data.map((r) => (
                <div key={r.id} className="surface space-y-1 p-4">
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-sm font-semibold">{r.customerName ?? 'Customer'}</span>
                    <span className="text-xs text-muted-foreground">{shortDate(r.createdAt)}</span>
                  </div>
                  <Rating value={r.rating} />
                  {r.comment && <p className="text-sm">{r.comment}</p>}
                </div>
              ))
            ) : (
              <Empty art="inbox" title="No reviews yet" />
            )}
          </TabsContent>
          <TabsContent value="about" className="surface space-y-2 p-4 text-sm">
            <h2 className="title-card">About {s.name}</h2>
            <p className="whitespace-pre-line">{s.about ?? s.description ?? 'This shop has not added a description yet.'}</p>
            {photos.length > 1 && (
              <>
                <h3 className="pt-2 title-card">Gallery</h3>
                <Gallery images={photos} alt={`${s.name} gallery`} className="aspect-[4/3] w-full max-w-lg rounded-xl" sizes="520px" thumbnails />
              </>
            )}
          </TabsContent>
        </Tabs>

        <aside className="surface h-fit p-4 text-sm @container">
          <div className="grid gap-4 @xl:grid-cols-2 @xl:grid-rows-[auto_1fr] @xl:gap-x-8">
          <div className="space-y-4">
          <h2 className="title-card">Shop information</h2>
          <dl className="space-y-3">
            {address && (
              <div className="flex gap-3">
                <MapPin aria-hidden className="size-4 shrink-0 text-muted-foreground" />
                <dt className="w-20 shrink-0 text-muted-foreground">Address</dt>
                <dd>{address}</dd>
              </div>
            )}
            {s.nazdikwalaId && (
              <div className="flex gap-3">
                <Hash aria-hidden className="size-4 shrink-0 text-muted-foreground" />
                <dt className="w-20 shrink-0 text-muted-foreground">Shop ID</dt>
                <dd className="font-medium">{s.nazdikwalaId}</dd>
              </div>
            )}
          </dl>
          </div>
          {s.operatingHours?.length > 0 && (
            <div className="border-t pt-3 @xl:row-span-2 @xl:border-l @xl:border-t-0 @xl:pl-8 @xl:pt-0">
              <p className="title-card mb-2 flex items-center gap-3"><Clock aria-hidden className="size-4 text-muted-foreground" />Timings</p>
              <dl className="space-y-1.5 text-xs">
                {s.operatingHours.map((h) => (
                  <div key={h.dayOfWeek} className="flex justify-between gap-3">
                    <dt className="text-muted-foreground">{days[h.dayOfWeek]}</dt>
                    <dd>{h.isClosed ? 'Closed' : `${h.opensAt} – ${h.closesAt}`}</dd>
                  </div>
                ))}
              </dl>
            </div>
          )}
          {s.whatsappNumber && (
            <Button asChild variant="outline" className="h-11 w-full self-start justify-self-start @xl:w-auto @xl:px-6">
              <a href={`https://wa.me/${s.whatsappNumber.replace(/\D/g, '')}`} target="_blank" rel="noopener noreferrer"><WhatsAppIcon />WhatsApp</a>
            </Button>
          )}
          </div>
        </aside>
      </div>
      <ShopQrDialog open={qr} onClose={() => setQr(false)} shop={s} />
      <Dialog open={info} onOpenChange={setInfo}>
        <DialogContent aria-describedby={undefined} className="max-h-[85dvh] overflow-y-auto sm:max-w-sm">
          <DialogTitle>Hours &amp; shop ID</DialogTitle>
          <div className="space-y-2 text-sm">
            {s.nazdikwalaId && <p className="flex justify-between"><span className="text-muted-foreground">Gloxal ID</span><b>{s.nazdikwalaId}</b></p>}
            {s.category && <p className="flex justify-between"><span className="text-muted-foreground">Category</span><span>{s.category}</span></p>}
            {address && <p className="flex justify-between gap-4"><span className="text-muted-foreground">Address</span><span className="text-right">{address}</span></p>}
            <div className="space-y-1 border-t pt-2">
              {(s.operatingHours ?? []).map((h) => (
                <p key={h.dayOfWeek} className="flex justify-between"><span className="text-muted-foreground">{days[h.dayOfWeek]}</span><span>{h.isClosed ? 'Closed' : `${h.opensAt} – ${h.closesAt}`}</span></p>
              ))}
            </div>
          </div>
        </DialogContent>
      </Dialog>
      <ReportShop shopId={s.id} name={s.name} open={report} onClose={() => setReport(false)} />
    </div>
  );
}
