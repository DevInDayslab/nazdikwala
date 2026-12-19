'use client';

/* Photos you can swipe, step through, and open full screen with zoom. */
import { ChevronLeft, ChevronRight, ImageOff, Maximize2 } from 'lucide-react';
import { useRef, useState } from 'react';
import { Dialog, DialogContent, DialogTitle } from '@/components/ui/dialog';
import { cn } from '@/lib/utils';
import { Photo } from './bits';

const arrow = 'absolute top-1/2 hidden size-9 -translate-y-1/2 items-center justify-center rounded-full bg-white/95 text-primary shadow md:flex';

function Track({ images, alt, index, onIndex, className, contain, sizes, onOpen, zoomable }: {
  images: (string | null)[]; alt: string; index: number; onIndex: (i: number) => void; className: string; contain?: boolean; sizes: string; onOpen?: () => void; zoomable?: boolean;
}) {
  const track = useRef<HTMLDivElement>(null);
  const [zoom, setZoom] = useState(false);
  const go = (i: number) => track.current?.scrollTo({ left: i * track.current.clientWidth, behavior: 'smooth' });
  return (
    <div className="relative">
      <div
        ref={(el) => {
          track.current = el;
          // Opens on the photo that was showing, not the first one.
          if (el && !el.dataset.placed && el.clientWidth) {
            el.dataset.placed = '1';
            el.scrollLeft = index * el.clientWidth;
          }
        }}
        onScroll={(e) => {
          const i = Math.round(e.currentTarget.scrollLeft / e.currentTarget.clientWidth);
          if (i !== index) {
            setZoom(false);
            onIndex(i);
          }
        }}
        className={cn('no-scrollbar flex snap-x snap-mandatory overflow-x-auto', zoom && 'overflow-hidden')}
      >
        {images.map((src, i) => (
          <button
            key={src ?? i}
            type="button"
            aria-label={zoomable ? 'Zoom' : 'Open photo'}
            onClick={zoomable ? () => setZoom((z) => !z) : onOpen}
            className={cn('w-full shrink-0 snap-center overflow-hidden', zoomable && (zoom ? 'cursor-zoom-out' : 'cursor-zoom-in'))}
          >
            <Photo src={src} alt={images.length > 1 ? `${alt}, photo ${i + 1}` : alt} className={cn(className, 'transition-transform duration-200', zoom && i === index && 'scale-[2]')} sizes={sizes} contain={contain} priority={i === 0} />
          </button>
        ))}
      </div>
      {images.length > 1 && (
        <>
          {index > 0 && <button type="button" aria-label="Previous photo" onClick={() => go(index - 1)} className={cn(arrow, 'left-3')}><ChevronLeft className="size-5" /></button>}
          {index < images.length - 1 && <button type="button" aria-label="Next photo" onClick={() => go(index + 1)} className={cn(arrow, 'right-3')}><ChevronRight className="size-5" /></button>}
          <span className="absolute bottom-3 right-3 rounded-full bg-black/55 px-2.5 py-0.5 text-xs font-medium text-white">{index + 1} / {images.length}</span>
        </>
      )}
    </div>
  );
}

export function Gallery({ images, alt, className, sizes, contain, thumbnails }: { images: string[]; alt: string; className: string; sizes: string; contain?: boolean; thumbnails?: boolean }) {
  const [index, setIndex] = useState(0);
  const [open, setOpen] = useState(false);
  const [jump, setJump] = useState(0);
  const all = images.length ? images : [null];
  return (
    <div className="space-y-2">
      <div className="relative">
        <Track key={jump} images={all} alt={alt} index={index} onIndex={setIndex} className={className} sizes={sizes} contain={contain} onOpen={() => images.length && setOpen(true)} />
        {images.length > 0 && (
          <button type="button" aria-label="View full screen" onClick={() => setOpen(true)} className="absolute bottom-3 left-3 flex size-8 items-center justify-center rounded-full bg-black/55 text-white">
            <Maximize2 className="size-4" />
          </button>
        )}
        {!images.length && <span className="sr-only"><ImageOff />No photos</span>}
      </div>
      {thumbnails && images.length > 1 && (
        <div className="no-scrollbar flex gap-2 overflow-x-auto">
          {images.map((src, i) => (
            <button key={src} type="button" aria-label={`Photo ${i + 1}`} aria-pressed={i === index} onClick={() => { setIndex(i); setJump((j) => j + 1); }} className={cn('shrink-0 rounded-lg border-2 border-transparent', i === index && 'border-primary')}>
              <Photo src={src} alt="" className="size-16 rounded-md" sizes="64px" />
            </button>
          ))}
        </div>
      )}
      <Dialog open={open} onOpenChange={setOpen}>
        <DialogContent aria-describedby={undefined} className="max-w-[min(96vw,56rem)] border-0 bg-black p-2 sm:max-w-[min(92vw,56rem)] [&>button]:z-10 [&>button]:text-white">
          <DialogTitle className="sr-only">{alt}</DialogTitle>
          <div className="pt-8">
            <Track images={all} alt={alt} index={index} onIndex={setIndex} className="h-[75dvh] w-full bg-black" sizes="92vw" contain zoomable />
          </div>
        </DialogContent>
      </Dialog>
    </div>
  );
}
