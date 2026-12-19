'use client';

import { useState } from 'react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { rupees } from '@/lib/format';
import type { Service } from '@/lib/types';
import { Empty, Photo } from '../shop/bits';

const slots = ['09:00', '11:00', '13:00', '15:00', '17:00', '19:00'];
const today = () => new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Kolkata' });

export function ServiceList({ services }: { services: Service[] }) {
  const { requireAuth } = useAuth();
  const [picked, setPicked] = useState<Service | null>(null);
  const [date, setDate] = useState('');
  const [time, setTime] = useState('');
  const [notes, setNotes] = useState('');
  const [busy, setBusy] = useState(false);

  const book = () =>
    requireAuth(async () => {
      setBusy(true);
      try {
        await api('/service-bookings', { method: 'POST', body: { serviceId: picked!.id, bookingDate: date, bookingTime: time, notes: notes || undefined } });
        toast.success('Booking requested. Track it under My account → Bookings.');
        setPicked(null);
      } catch (e) {
        toast.error((e as Error).message);
      } finally {
        setBusy(false);
      }
    });

  if (!services.length) return <Empty art="service" title="No services listed yet" />;
  return (
    <>
      <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
        {services.map((service) => (
          <div key={service.id} className="surface flex gap-3 p-3">
            <Photo src={service.imageUrl} alt="" className="size-24 shrink-0 rounded-lg" sizes="96px" />
            <div className="flex min-w-0 flex-1 flex-col gap-1">
              <h3 className="text-sm font-semibold">{service.name}</h3>
              <p className="line-clamp-2 text-xs text-muted-foreground">{service.description}</p>
              <div className="mt-auto flex items-center justify-between gap-2">
                <span className="text-sm font-bold">
                  {rupees(service.priceMinor)}
                  {service.durationMinutes ? <span className="font-normal text-muted-foreground"> • {service.durationMinutes} min</span> : null}
                </span>
                <Button size="sm" variant="outline" onClick={() => requireAuth(() => { setPicked(service); setDate(today()); setTime(''); })}>Book</Button>
              </div>
            </div>
          </div>
        ))}
      </div>
      <Dialog open={Boolean(picked)} onOpenChange={(open) => !open && setPicked(null)}>
        <DialogContent className="sm:max-w-sm">
          <DialogHeader>
            <DialogTitle>Book {picked?.name}</DialogTitle>
            <DialogDescription>Choose a day and time. The provider confirms it.</DialogDescription>
          </DialogHeader>
          <Input type="date" aria-label="Date" min={today()} value={date} onChange={(e) => setDate(e.target.value)} />
          <div className="grid grid-cols-3 gap-2" role="group" aria-label="Time">
            {slots.map((slot) => (
              <Button key={slot} type="button" variant={time === slot ? 'default' : 'outline'} aria-pressed={time === slot} onClick={() => setTime(slot)}>{slot}</Button>
            ))}
          </div>
          <Textarea aria-label="Notes" placeholder="Anything they should know? (optional)" value={notes} maxLength={500} onChange={(e) => setNotes(e.target.value)} />
          <Button disabled={!date || !time || busy} onClick={book}>{busy ? 'Booking…' : 'Request booking'}</Button>
        </DialogContent>
      </Dialog>
    </>
  );
}
