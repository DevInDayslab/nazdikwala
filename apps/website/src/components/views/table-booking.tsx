'use client';

import { useState } from 'react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle, DialogTrigger } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';

const today = () => new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Kolkata' });

export function BookTable({ shopId, name }: { shopId: string; name: string }) {
  const { requireAuth } = useAuth();
  const [open, setOpen] = useState(false);
  const [date, setDate] = useState('');
  const [time, setTime] = useState('19:00');
  const [guests, setGuests] = useState(2);
  const [notes, setNotes] = useState('');
  const book = () =>
    requireAuth(() =>
      api('/table-bookings', { method: 'POST', body: { vendorId: shopId, bookingDate: date, bookingTime: time, guestCount: guests, notes: notes.trim() || undefined } }).then(
        () => { toast.success('Table requested. Track it under My account → Bookings.'); setOpen(false); },
        (e) => toast.error(e.message),
      ),
    );
  return (
    <Dialog open={open} onOpenChange={(v) => { setOpen(v); if (v) setDate(today()); }}>
      <DialogTrigger asChild><Button variant="outline">Book a table</Button></DialogTrigger>
      <DialogContent className="sm:max-w-sm">
        <DialogHeader>
          <DialogTitle>Book a table</DialogTitle>
          <DialogDescription>{name} confirms your request.</DialogDescription>
        </DialogHeader>
        <Input type="date" aria-label="Date" min={today()} value={date} onChange={(e) => setDate(e.target.value)} />
        <Input type="time" aria-label="Time" value={time} onChange={(e) => setTime(e.target.value)} />
        <label className="text-sm font-medium">Guests
          <Input type="number" min={1} max={20} value={guests} onChange={(e) => setGuests(Math.min(20, Math.max(1, Number(e.target.value))))} />
        </label>
        <Textarea aria-label="Notes" placeholder="Anything they should know? (optional)" maxLength={500} value={notes} onChange={(e) => setNotes(e.target.value)} />
        <Button disabled={!date || !time} onClick={book}>Request table</Button>
      </DialogContent>
    </Dialog>
  );
}
