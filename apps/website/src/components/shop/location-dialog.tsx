'use client';

import { LocateFixed, MapPin } from 'lucide-react';
import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { searchPlaces, useLocation, type FoundPlace } from '@/lib/location';

export default function LocationDialog() {
  const { pickerOpen, setPickerOpen, detect, detecting, error, choose } = useLocation();
  const [query, setQuery] = useState('');
  const [results, setResults] = useState<{ query: string; places: FoundPlace[] }>({ query: '', places: [] });
  const term = query.trim();

  useEffect(() => {
    if (term.length < 3) return;
    const controller = new AbortController();
    const timer = setTimeout(() => {
      searchPlaces(term, controller.signal)
        .then((places) => setResults({ query: term, places }))
        .catch(() => {});
    }, 500);
    return () => {
      clearTimeout(timer);
      controller.abort();
    };
  }, [term]);

  const places = term.length >= 3 ? results.places : [];
  return (
    <Dialog open={pickerOpen} onOpenChange={setPickerOpen}>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>Choose your location</DialogTitle>
          <DialogDescription>We show what is near you.</DialogDescription>
        </DialogHeader>
        <Button variant="outline" className="h-11 justify-start" onClick={detect} disabled={detecting}>
          <LocateFixed /> {detecting ? 'Finding you…' : 'Use my current location'}
        </Button>
        {error && <p className="text-sm text-destructive">{error}</p>}
        <Input
          aria-label="Search for your area"
          placeholder="Search area, street or city"
          className="h-11"
          value={query}
          onChange={(e) => setQuery(e.target.value)}
        />
        <ul className="max-h-64 overflow-y-auto">
          {places.map((place) => (
            <li key={`${place.lat},${place.lng}`}>
              <button
                type="button"
                onClick={() => { choose({ lat: place.lat, lng: place.lng, label: place.label }); setQuery(''); }}
                className="flex w-full items-center gap-2 rounded-md px-2 py-2.5 text-left text-sm hover:bg-muted"
              >
                <MapPin className="size-4 shrink-0 text-muted-foreground" />
                <span className="min-w-0">
                  <span className="block truncate">{place.label}</span>
                  {place.detail && <span className="block truncate text-xs text-muted-foreground">{place.detail}</span>}
                </span>
              </button>
            </li>
          ))}
          {term.length >= 3 && results.query === term && !places.length && (
            <li className="px-2 py-2 text-sm text-muted-foreground">No places found.</li>
          )}
        </ul>
        <p className="text-[11px] text-muted-foreground">Place search © OpenStreetMap contributors</p>
      </DialogContent>
    </Dialog>
  );
}
