'use client';

/* The shop's Gloxal QR card, the same one the app shows. */
import { Share2 } from 'lucide-react';
import { useEffect, useState } from 'react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogTitle } from '@/components/ui/dialog';

export const shopLink = (id: string, code?: string | null) => `https://www.gloxal.com/${code ? encodeURIComponent(code) : `shops/${id}`}`;

export async function shareLink(title: string, url: string) {
  if (navigator.share) return navigator.share({ title, url }).catch(() => {});
  await navigator.clipboard.writeText(url);
  toast.success('Link copied');
}

export function ShopQrDialog({ open, onClose, shop }: { open: boolean; onClose: () => void; shop: { id: string; name: string; nazdikwalaId: string | null } }) {
  const link = shopLink(shop.id, shop.nazdikwalaId);
  const [qr, setQr] = useState('');
  useEffect(() => {
    if (open) import('qrcode').then(({ default: QR }) => QR.toDataURL(link, { margin: 2, width: 512, color: { dark: '#020431', light: '#ffffff' } }).then(setQr));
  }, [open, link]);
  return (
    <Dialog open={open} onOpenChange={(next) => !next && onClose()}>
      <DialogContent aria-describedby={undefined} className="max-h-[95dvh] w-fit max-w-[92vw] gap-3 overflow-y-auto p-3 sm:max-w-sm">
        <DialogTitle className="sr-only">Shop QR</DialogTitle>
        {/* Placed as in the app's card. cqw is the card's own width, so nothing inside may sit on the container itself. */}
        <div className="@container relative mt-6 aspect-[3/4] w-[min(80vw,20rem)] overflow-hidden rounded-2xl bg-[#020431] bg-cover bg-center text-center text-white" style={{ backgroundImage: 'url(/img/shop-card-bg.jpg)' }}>
          <div className="absolute inset-x-0 top-[6.7cqw] space-y-[2.8cqw]">
            <p className="flex items-center justify-center gap-[2.2cqw] text-[6.1cqw] font-bold leading-none"><img src="/img/mark.webp" alt="" className="size-[8.3cqw]" />Gloxal</p>
            <p className="text-[5.3cqw] font-semibold leading-tight">Scan to visit this shop</p>
          </div>
          <div className="absolute left-1/2 top-[29.4cqw] size-[47.8cqw] -translate-x-1/2 rounded-[4cqw] bg-white p-[2cqw] shadow-[0_0_24px_rgba(249,115,22,0.35)]">
            {qr && <img src={qr} alt={`QR code for ${shop.name}`} className="size-full" />}
          </div>
          <div className="absolute inset-x-[10cqw] top-[82cqw] space-y-[1.7cqw] rounded-[4.4cqw] border border-white/10 bg-white/[0.07] px-[3.9cqw] py-[2.2cqw]">
            <p className="line-clamp-2 text-[4.4cqw] font-bold leading-tight">{shop.name}</p>
            {shop.nazdikwalaId && <p className="inline-block rounded-full border border-brand px-[2.8cqw] py-[0.8cqw] text-[3.9cqw] font-semibold leading-tight tracking-wide text-brand">{shop.nazdikwalaId}</p>}
          </div>
        </div>
        <Button className="h-11 rounded-full" onClick={() => shareLink(shop.name, link)}><Share2 /> Share shop link</Button>
      </DialogContent>
    </Dialog>
  );
}
