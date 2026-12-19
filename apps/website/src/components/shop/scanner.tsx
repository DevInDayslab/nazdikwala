'use client';

/* One camera for both lookups, as in the app: AI photo search, or a shop's QR code. */
import { useRouter } from 'next/navigation';
import { Camera, Images, ScanSearch } from 'lucide-react';
import { useEffect, useEffectEvent, useRef, useState } from 'react';
import { toast } from 'sonner';
import { Dialog, DialogContent, DialogTitle, DialogTrigger } from '@/components/ui/dialog';
import { handOff } from '@/lib/handoff';
import { readQr, readQrFile, shopPath } from '@/lib/qr';
import { cn } from '@/lib/utils';

export type Mode = 'photo' | 'qr';

function Scanner({ start, done }: { start: Mode; done: () => void }) {
  const router = useRouter();
  const video = useRef<HTMLVideoElement>(null);
  const [mode, setMode] = useState<Mode>(start);
  const [camera, setCamera] = useState<'starting' | 'on' | 'off'>('starting');
  const [hint, setHint] = useState<string | null>(null);

  useEffect(() => {
    let stream: MediaStream | null = null;
    let closed = false;
    Promise.resolve()
      .then(() => navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' } }))
      .then((s) => {
        if (closed) return s.getTracks().forEach((t) => t.stop());
        stream = s;
        if (video.current) video.current.srcObject = s;
        setCamera('on');
      })
      .catch(() => !closed && setCamera('off'));
    return () => {
      closed = true;
      stream?.getTracks().forEach((t) => t.stop());
    };
  }, []);

  const openShop = (text: string) => {
    const path = shopPath(text);
    if (!path) return setHint('That QR code is not a Gloxal shop.');
    done();
    router.push(path);
  };
  const search = (photo: File) => {
    handOff(photo);
    done();
    router.push('/find/');
  };

  const look = useEffectEvent(async () => {
    const v = video.current;
    if (!v?.videoWidth) return;
    const text = await readQr(v, v.videoWidth, v.videoHeight);
    if (text) openShop(text);
  });
  useEffect(() => {
    if (mode !== 'qr' || camera !== 'on') return;
    const timer = setInterval(look, 400);
    return () => clearInterval(timer);
  }, [mode, camera]);

  const capture = () => {
    const v = video.current;
    if (!v?.videoWidth) return;
    const canvas = document.createElement('canvas');
    canvas.width = v.videoWidth;
    canvas.height = v.videoHeight;
    canvas.getContext('2d')!.drawImage(v, 0, 0);
    canvas.toBlob((blob) => blob && search(new File([blob], 'capture.jpg', { type: 'image/jpeg' })), 'image/jpeg', 0.9);
  };

  const pick = async (file?: File) => {
    if (!file) return;
    if (mode === 'photo') return search(file);
    try {
      const text = await readQrFile(file);
      if (text) openShop(text);
      else setHint('No QR code found in that photo.');
    } catch {
      toast.error('Could not read that photo.');
    }
  };

  return (
    <div className="flex flex-col gap-4">
      <div role="group" aria-label="Scanner mode" className="mx-auto grid grid-cols-2 gap-1 rounded-full bg-white/10 p-1 text-sm font-medium">
        {([['photo', 'AI search'], ['qr', 'Scan shop QR']] as const).map(([value, text]) => (
          <button key={value} type="button" aria-pressed={mode === value} onClick={() => { setMode(value); setHint(null); }} className={cn('rounded-full px-4 py-2', mode === value ? 'bg-white text-primary' : 'text-white/80')}>
            {text}
          </button>
        ))}
      </div>

      <div className="relative aspect-[3/4] max-h-[55dvh] w-full overflow-hidden rounded-2xl bg-white/5">
        <video ref={video} autoPlay playsInline muted className="size-full object-cover" />
        {camera === 'on' ? (
          <span aria-hidden className={cn('absolute inset-0 m-auto rounded-2xl border-2 border-white/80', mode === 'qr' ? 'size-52' : 'size-64')} />
        ) : (
          <p className="absolute inset-0 flex items-center justify-center p-6 text-center text-sm text-white/80">
            {camera === 'starting' ? 'Starting the camera…' : 'The camera isn’t available. Allow camera access, or choose a photo from your gallery.'}
          </p>
        )}
      </div>

      <p aria-live="polite" className="min-h-5 text-center text-sm text-white/80">
        {hint ?? (mode === 'qr' ? 'Point at a Gloxal shop’s QR code.' : 'Take a photo of a product to find it nearby.')}
      </p>

      <div className="grid grid-cols-3 items-center justify-items-center">
        <label className="flex cursor-pointer flex-col items-center gap-1 text-xs">
          <span className="flex size-11 items-center justify-center rounded-full bg-white/10"><Images className="size-5" /></span>
          Gallery
          <input type="file" accept="image/*" className="sr-only" onChange={(e) => { pick(e.target.files?.[0]); e.target.value = ''; }} />
        </label>
        {mode === 'photo' && (
          <button type="button" onClick={capture} disabled={camera !== 'on'} className="flex flex-col items-center gap-1 text-xs disabled:opacity-40">
            <span className="flex size-16 items-center justify-center rounded-full border-4 border-white/40 bg-white text-primary"><Camera className="size-6" /></span>
            Capture
          </button>
        )}
      </div>
    </div>
  );
}

/** Opens the scanner from any trigger, in the mode that trigger is about. */
export function ScannerDialog({ mode = 'photo', children }: { mode?: Mode; children: React.ReactNode }) {
  const [open, setOpen] = useState(false);
  return (
    <Dialog open={open} onOpenChange={setOpen}>
      <DialogTrigger asChild>{children}</DialogTrigger>
      <DialogContent aria-describedby={undefined} className="max-h-[95dvh] overflow-y-auto border-0 bg-[#0b0e24] p-4 text-white sm:max-w-sm [&>button]:text-white">
        <DialogTitle className="text-center text-base">Scan</DialogTitle>
        <Scanner start={mode} done={() => setOpen(false)} />
      </DialogContent>
    </Dialog>
  );
}

export function ScannerButton() {
  return (
    <ScannerDialog>
      <button type="button" aria-label="Scan a QR code or search with a photo" title="Scan a QR code or search with a photo" className="mr-1 flex size-9 shrink-0 items-center justify-center rounded-full text-primary hover:bg-secondary">
        <ScanSearch aria-hidden className="size-5" />
      </button>
    </ScannerDialog>
  );
}
