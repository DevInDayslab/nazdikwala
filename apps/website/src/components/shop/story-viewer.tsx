'use client';

/* Full screen stories, with the app's controls: tap to step, hold to pause, swipe to change shop. */
import { ChevronLeft, ChevronRight, Pause, Play, X } from 'lucide-react';
import Link from 'next/link';
import { useRef, useState } from 'react';
import { Dialog, DialogContent, DialogTitle } from '@/components/ui/dialog';
import { mediaUrl } from '@/lib/format';
import { cn } from '@/lib/utils';
import { Photo } from './bits';

export type Story = {
  id: string;
  type: string;
  imageUrl?: string | null;
  videoUrl?: string | null;
  text?: string | null;
  bgColor?: string | null;
  createdAt?: string;
  overlays?: { text: string; x: number; y: number; scale: number; rotation: number; color: string }[];
};
export type Ring = { vendorId: string; vendorName: string; imageUrl: string | null; stories: Story[] };

const SECONDS = 5;
const ago = (date?: string) => {
  if (!date) return '';
  const minutes = Math.max(1, Math.round((Date.now() - new Date(date).getTime()) / 60_000));
  return minutes < 60 ? `${minutes}m` : minutes < 1440 ? `${Math.round(minutes / 60)}h` : `${Math.round(minutes / 1440)}d`;
};
const arrow = 'hidden size-11 shrink-0 items-center justify-center rounded-full bg-white/15 text-white hover:bg-white/30 disabled:invisible sm:flex';
const icon = 'flex size-10 items-center justify-center rounded-full text-white hover:bg-white/15';

export function StoryViewer({ rings, start, onClose }: { rings: Ring[]; start: number; onClose: () => void }) {
  const [at, setAt] = useState({ ring: start, story: 0 });
  const [paused, setPaused] = useState(false);
  const [held, setHeld] = useState(false);
  const [loaded, setLoaded] = useState('');
  const video = useRef<HTMLVideoElement>(null);
  const bar = useRef<HTMLSpanElement>(null);
  const press = useRef<{ x: number; y: number; time: number } | null>(null);

  const ring = rings[at.ring];
  const story = ring.stories[at.story];
  const isVideo = story.type === 'video';
  const ready = loaded === story.id || (!isVideo && !story.imageUrl);
  const stopped = paused || held;

  const showRing = (index: number) => (index < 0 || index >= rings.length ? onClose() : setAt({ ring: index, story: 0 }));
  const next = () => (at.story + 1 < ring.stories.length ? setAt({ ...at, story: at.story + 1 }) : showRing(at.ring + 1));
  const previous = () => {
    if (at.story > 0) setAt({ ...at, story: at.story - 1 });
    else if (at.ring > 0) setAt({ ring: at.ring - 1, story: rings[at.ring - 1].stories.length - 1 });
  };
  const atStart = at.ring === 0 && at.story === 0;

  const hold = (on: boolean) => {
    setHeld(on);
    if (on) video.current?.pause();
    else if (!paused) video.current?.play();
  };
  const release = (e: React.PointerEvent<HTMLDivElement>) => {
    const from = press.current;
    press.current = null;
    hold(false);
    if (!from) return;
    const dx = e.clientX - from.x;
    const dy = e.clientY - from.y;
    if (dy > 80 && dy > Math.abs(dx)) return onClose();
    if (Math.abs(dx) > 60) return showRing(Math.max(0, at.ring + (dx < 0 ? 1 : -1)));
    if (Date.now() - from.time > 300) return;
    const box = e.currentTarget.getBoundingClientRect();
    if (e.clientX - box.left < box.width / 3) previous();
    else next();
  };

  return (
    <Dialog open onOpenChange={(open) => !open && onClose()}>
      <DialogContent
        aria-describedby={undefined}
        showCloseButton={false}
        onKeyDown={(e) => {
          if (e.key === 'ArrowRight') next();
          if (e.key === 'ArrowLeft') previous();
          if (e.key === ' ' && e.target === e.currentTarget) {
            e.preventDefault();
            setPaused((v) => !v);
          }
        }}
        onOpenAutoFocus={(e) => {
          e.preventDefault();
          (e.currentTarget as HTMLElement).focus();
        }}
        className="left-0 top-0 flex h-dvh w-screen max-w-none translate-x-0 translate-y-0 items-center justify-center gap-4 rounded-none border-0 bg-[#0b0b10] p-0 outline-none sm:max-w-none sm:p-4"
      >
        <DialogTitle className="sr-only">Stories from {ring.vendorName}</DialogTitle>
        <button type="button" aria-label="Previous story" disabled={atStart} onClick={previous} className={arrow}><ChevronLeft className="size-6" /></button>

        <div className="relative h-full w-full overflow-hidden bg-primary text-white sm:aspect-[9/16] sm:w-auto sm:max-w-[calc(100vw-10rem)] sm:rounded-2xl" style={story.bgColor ? { background: story.bgColor } : undefined}>
          {isVideo ? (
            <video
              key={story.id}
              ref={video}
              src={mediaUrl(story.videoUrl) ?? undefined}
              autoPlay
              playsInline
              onLoadedData={() => setLoaded(story.id)}
              onTimeUpdate={(e) => bar.current && (bar.current.style.width = `${(e.currentTarget.currentTime / e.currentTarget.duration) * 100}%`)}
              onEnded={next}
              className="absolute inset-0 size-full object-contain"
            />
          ) : story.imageUrl ? (
            // A plain image, so the timer can wait until it has arrived.
            <img
              key={story.id}
              ref={(el) => {
                if (el?.complete && loaded !== story.id) setLoaded(story.id);
              }}
              src={mediaUrl(story.imageUrl) ?? undefined}
              alt={story.text ?? ''}
              onLoad={() => setLoaded(story.id)}
              onError={() => setLoaded(story.id)}
              className="absolute inset-0 size-full object-contain"
            />
          ) : null}

          <div
            className="@container absolute inset-0 touch-none select-none"
            onPointerDown={(e) => {
              press.current = { x: e.clientX, y: e.clientY, time: Date.now() };
              hold(true);
            }}
            onPointerUp={release}
            onPointerCancel={() => {
              press.current = null;
              hold(false);
            }}
          >
            {story.overlays?.length ? (
              story.overlays.map((o, i) => (
                <p key={i} className="absolute w-max max-w-[90%] text-center font-extrabold leading-tight drop-shadow-lg" style={{ left: `${o.x * 100}%`, top: `${o.y * 100}%`, color: o.color, fontSize: `${7.5 * o.scale}cqw`, transform: `translate(-50%, -50%) rotate(${o.rotation}rad)` }}>{o.text}</p>
              ))
            ) : story.text ? (
              <p className={cn('absolute inset-x-5 break-words text-center drop-shadow-lg', !story.imageUrl && !isVideo ? 'top-1/2 -translate-y-1/2 text-2xl font-bold leading-snug' : 'bottom-24 text-lg font-semibold')}>{story.text}</p>
            ) : null}
          </div>

          <div className="pointer-events-none absolute inset-x-0 top-0 bg-gradient-to-b from-black/60 to-transparent px-3 pb-8 pt-[max(0.75rem,env(safe-area-inset-top))]">
            <div className="flex gap-1">
              {ring.stories.map((s, i) => (
                <span key={s.id} className="h-0.5 flex-1 overflow-hidden rounded-full bg-white/35">
                  {i < at.story ? (
                    <span className="block h-full w-full bg-white" />
                  ) : i > at.story ? null : isVideo ? (
                    <span ref={bar} className="block h-full w-0 bg-white" />
                  ) : (
                    <span
                      key={s.id}
                      onAnimationEnd={next}
                      className="block h-full w-full origin-left animate-[story-progress_linear_forwards] bg-white"
                      style={{ animationDuration: `${SECONDS}s`, animationPlayState: stopped || !ready ? 'paused' : 'running' }}
                    />
                  )}
                </span>
              ))}
            </div>
            <div className="pointer-events-auto mt-2 flex items-center gap-1">
              <Link href={`/shops/${ring.vendorId}/`} className="flex min-w-0 flex-1 items-center gap-2">
                <Photo src={ring.imageUrl} alt="" className="size-9 shrink-0 rounded-full" sizes="36px" />
                <span className="truncate text-sm font-semibold">{ring.vendorName}</span>
                <span className="shrink-0 text-xs text-white/70">{ago(story.createdAt)}</span>
              </Link>
              <button
                type="button"
                aria-label={paused ? 'Play' : 'Pause'}
                onClick={() => {
                  setPaused(!paused);
                  if (paused) video.current?.play();
                  else video.current?.pause();
                }}
                className={icon}
              >
                {paused ? <Play className="size-5" /> : <Pause className="size-5" />}
              </button>
              <button type="button" aria-label="Close stories" onClick={onClose} className={icon}><X className="size-6" /></button>
            </div>
          </div>

          <Link href={`/shops/${ring.vendorId}/`} className="absolute bottom-[max(1.25rem,env(safe-area-inset-bottom))] left-1/2 -translate-x-1/2 whitespace-nowrap rounded-full bg-white px-6 py-2.5 text-sm font-semibold text-primary shadow-lg">
            Visit Shop
          </Link>
        </div>

        <button type="button" aria-label="Next story" onClick={next} className={arrow}><ChevronRight className="size-6" /></button>
      </DialogContent>
    </Dialog>
  );
}
