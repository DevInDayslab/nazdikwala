'use client';

import { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';

export type Place = { lat: number; lng: number; label: string };
/** A search result, with the line that tells places of the same name apart. */
export type FoundPlace = Place & { detail: string };

type LocationState = {
  /** Null until the visitor shares or picks a place. */
  place: Place | null;
  /** False until the saved place has been read, so nothing flashes. */
  ready: boolean;
  detecting: boolean;
  error: string | null;
  detect: () => void;
  choose: (place: Place) => void;
  pickerOpen: boolean;
  setPickerOpen: (open: boolean) => void;
};

const KEY = 'gloxal.place';
const Context = createContext<LocationState | null>(null);

// OpenStreetMap geocoder: no key needed. Coordinates are rounded to about 100 m before they leave.
const GEO = 'https://nominatim.openstreetmap.org';

type Osm = { lat: string; lon: string; display_name: string; address?: Record<string, string> };

function shortName(result: Osm): string {
  const a = result.address ?? {};
  const area = a.suburb ?? a.neighbourhood ?? a.village ?? a.town ?? a.city_district;
  const city = a.city ?? a.town ?? a.state_district ?? a.county;
  const name = [...new Set([area, city].filter(Boolean))].join(', ');
  return name || result.display_name.split(',').slice(0, 2).join(',');
}

// As in the mobile app: the street and district under the name, plus the state.
function detailOf(result: Osm, label: string): string {
  const a = result.address ?? {};
  const named = label.split(', ');
  const parts = [a.road, a.state_district ?? a.county, a.state];
  return [...new Set(parts.filter((part): part is string => Boolean(part) && !named.includes(part!)))].join(', ');
}

export async function searchPlaces(query: string, signal?: AbortSignal): Promise<FoundPlace[]> {
  const url = `${GEO}/search?format=jsonv2&addressdetails=1&limit=6&countrycodes=in&q=${encodeURIComponent(query)}`;
  const results: Osm[] = await (await fetch(url, { signal })).json();
  const places = results.map((r) => {
    const label = shortName(r);
    return { lat: Number(r.lat), lng: Number(r.lon), label, detail: detailOf(r, label) };
  });
  // A city, its district and its tehsil read the same, so only the first is offered.
  return places.filter((place, i) => places.findIndex((o) => o.label === place.label && o.detail === place.detail) === i);
}

const UNNAMED = 'Current location';

/** The locality and district a visitor is standing in. */
async function nameOf(lat: number, lng: number): Promise<string> {
  const url = `${GEO}/reverse?format=jsonv2&addressdetails=1&zoom=16&lat=${lat.toFixed(3)}&lon=${lng.toFixed(3)}`;
  // The free geocoder sometimes turns a request away, so it is asked once more.
  for (const wait of [0, 1200]) {
    await new Promise((done) => setTimeout(done, wait));
    try {
      const result: Osm = await (await fetch(url)).json();
      const a = result.address ?? {};
      const locality = a.neighbourhood ?? a.suburb ?? a.village ?? a.town ?? a.city_district;
      const district = a.state_district ?? a.city ?? a.county;
      return [...new Set([locality, district].filter(Boolean))].join(', ') || shortName(result);
    } catch {}
  }
  return UNNAMED;
}

export function LocationProvider({ children }: { children: React.ReactNode }) {
  const [place, setPlace] = useState<Place | null>(null);
  const [ready, setReady] = useState(false);
  const [detecting, setDetecting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [pickerOpen, setPickerOpen] = useState(false);

  const choose = useCallback((next: Place) => {
    setPlace(next);
    setError(null);
    setPickerOpen(false);
    localStorage.setItem(KEY, JSON.stringify(next));
  }, []);

  const detect = useCallback(() => {
    if (!navigator.geolocation) {
      setError('This browser cannot share location. Search for your area instead.');
      return;
    }
    setDetecting(true);
    setError(null);
    navigator.geolocation.getCurrentPosition(
      async ({ coords }) => {
        const { latitude: lat, longitude: lng } = coords;
        choose({ lat, lng, label: await nameOf(lat, lng) });
        setDetecting(false);
      },
      () => {
        setDetecting(false);
        setError('Location is blocked. Search for your area instead.');
        setPickerOpen(true);
      },
      { timeout: 10_000, maximumAge: 300_000 },
    );
  }, [choose]);

  useEffect(() => {
    let saved: Place | null = null;
    try {
      saved = JSON.parse(localStorage.getItem(KEY) ?? 'null');
    } catch {}
    // Reading storage after mount keeps the server and first client render identical.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    setPlace(saved);
    setReady(true);
    if (!saved) detect();
    // A place saved while the address lookup was failing gets its name now.
    else if (saved.label === UNNAMED) {
      nameOf(saved.lat, saved.lng).then((label) => {
        if (label !== UNNAMED) choose({ ...saved, label });
      });
    }
  }, [detect, choose]);

  const value = useMemo(
    () => ({ place, ready, detecting, error, detect, choose, pickerOpen, setPickerOpen }),
    [place, ready, detecting, error, detect, choose, pickerOpen],
  );
  return <Context.Provider value={value}>{children}</Context.Provider>;
}

export function useLocation() {
  const value = useContext(Context);
  if (!value) throw new Error('useLocation needs LocationProvider');
  return value;
}
