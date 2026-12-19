'use client';

import { Trash2 } from 'lucide-react';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { api } from '@/lib/api';
import { useLocation } from '@/lib/location';
import type { Address } from '@/lib/types';
import { Empty, GridSkeleton } from '../shop/bits';

const fields = [
  ['label', 'Label (Home, Work…)', true],
  ['addressLine', 'House, street, area', true],
  ['landmark', 'Landmark', false],
  ['city', 'City', true],
  ['state', 'State', false],
  ['postalCode', 'PIN code', true],
] as const;

export function AddressForm({ onSaved }: { onSaved: (address: Address) => void }) {
  const { place } = useLocation();
  const [busy, setBusy] = useState(false);
  const submit = async (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    const values = Object.fromEntries([...new FormData(event.currentTarget)].filter(([, v]) => String(v).trim()));
    setBusy(true);
    try {
      onSaved(await api<Address>('/me/addresses', { method: 'POST', body: { ...values, latitude: place?.lat, longitude: place?.lng } }));
    } catch (e) {
      toast.error((e as Error).message);
    } finally {
      setBusy(false);
    }
  };
  return (
    <form onSubmit={submit} className="grid grid-cols-1 gap-2 sm:grid-cols-2">
      {fields.map(([name, text, required]) => (
        <Input key={name} name={name} aria-label={text} placeholder={text} required={required} autoComplete={name === 'postalCode' ? 'postal-code' : undefined} />
      ))}
      <Button type="submit" disabled={busy} className="sm:col-span-2">{busy ? 'Saving…' : 'Save address'}</Button>
    </form>
  );
}

export function AddressBook() {
  const { data, mutate } = useSWR<{ data: Address[] } | Address[]>('/me/addresses');
  const [adding, setAdding] = useState(false);
  if (!data) return <GridSkeleton count={2} />;
  const list = Array.isArray(data) ? data : data.data;
  const remove = async (id: string) => {
    if (!confirm('Delete this address?')) return;
    await api(`/me/addresses/${id}`, { method: 'DELETE' }).then(() => mutate(), (e) => toast.error(e.message));
  };
  return (
    <div className="space-y-3">
      {!list.length && !adding && <Empty art="saved" title="No saved addresses" />}
      {list.map((a) => (
        <div key={a.id} className="surface flex items-start justify-between gap-3 p-4">
          <div>
            <p className="text-sm font-semibold">{a.label}</p>
            <p className="text-sm text-muted-foreground">{[a.addressLine, a.landmark, a.city, a.postalCode].filter(Boolean).join(', ')}</p>
          </div>
          <Button variant="ghost" size="icon" aria-label={`Delete ${a.label}`} onClick={() => remove(a.id)}><Trash2 className="text-destructive" /></Button>
        </div>
      ))}
      {adding ? <AddressForm onSaved={() => { mutate(); setAdding(false); }} /> : <Button variant="outline" onClick={() => setAdding(true)}>Add new address</Button>}
    </div>
  );
}
