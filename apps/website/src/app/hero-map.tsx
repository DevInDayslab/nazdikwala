'use client';

import { useEffect, useRef, useState } from 'react';
import { Icon } from './icons';

type Point = [number, number];

type Place = {
  id: string;
  need: string;
  name: string;
  image: string;
  distance: string;
  walk: string;
  action: string;
  /** Street corners from "you" to the shop, in the 600×560 map space. */
  route: Point[];
};

const YOU: Point = [310, 470];

const places: Place[] = [
  {
    id: 'kirana',
    need: 'Groceries',
    name: 'Kirana store',
    image: 'grocery-kirana',
    distance: '0.4 km',
    walk: '5 min walk',
    action: 'Order',
    route: [YOU, [230, 470], [230, 370], [90, 370]],
  },
  {
    id: 'sweets',
    need: 'Sweets',
    name: 'Sweet shop',
    image: 'bakery-sweets',
    distance: '0.7 km',
    walk: '9 min walk',
    action: 'Order',
    route: [YOU, [230, 470], [230, 90]],
  },
  {
    id: 'dinner',
    need: 'Dinner',
    name: 'Family restaurant',
    image: 'restaurant-food',
    distance: '0.6 km',
    walk: '8 min walk',
    action: 'Book a table',
    route: [YOU, [390, 470], [390, 230], [510, 230]],
  },
  {
    id: 'salon',
    need: 'A haircut',
    name: 'Neighbourhood salon',
    image: 'salons-grooming',
    distance: '0.9 km',
    walk: '11 min walk',
    action: 'Book a slot',
    route: [YOU, [390, 470], [390, 90], [510, 90]],
  },
  {
    id: 'pharmacy',
    need: 'Medicines',
    name: 'Chemist',
    image: 'pharmacy-chemist',
    distance: '0.5 km',
    walk: '6 min walk',
    action: 'Order',
    route: [YOU, [230, 470], [230, 230], [90, 230]],
  },
  {
    id: 'repair',
    need: 'A plumber',
    name: 'Plumbing service',
    image: 'plumbers',
    distance: '0.8 km',
    walk: 'Comes to you',
    action: 'Book a visit',
    route: [YOU, [390, 470], [390, 370], [510, 370]],
  },
];

/** Turns street corners into a path with softly rounded turns. */
function roundedPath(points: Point[], radius = 22) {
  let d = `M${points[0][0]} ${points[0][1]}`;
  for (let i = 1; i < points.length - 1; i++) {
    const [px, py] = points[i - 1];
    const [x, y] = points[i];
    const [nx, ny] = points[i + 1];
    const inLen = Math.hypot(x - px, y - py);
    const outLen = Math.hypot(nx - x, ny - y);
    const r = Math.min(radius, inLen / 2, outLen / 2);
    d += ` L${x - ((x - px) / inLen) * r} ${y - ((y - py) / inLen) * r}`;
    d += ` Q${x} ${y} ${x + ((nx - x) / outLen) * r} ${y + ((ny - y) / outLen) * r}`;
  }
  const [lx, ly] = points[points.length - 1];
  return `${d} L${lx} ${ly}`;
}

const blocks: [number, number, number, number][] = [
  [8, 8, 58, 58], [114, 8, 92, 58], [254, 8, 112, 58], [414, 8, 72, 58], [534, 8, 58, 58],
  [8, 114, 58, 92], [114, 114, 92, 92], [254, 114, 112, 92], [414, 114, 72, 92], [534, 114, 58, 92],
  [8, 254, 58, 92], [114, 254, 92, 92], [414, 254, 72, 92], [534, 254, 58, 92],
  [8, 394, 58, 52], [114, 394, 92, 52], [254, 394, 112, 52], [414, 394, 72, 52], [534, 394, 58, 52],
  [8, 494, 58, 58], [114, 494, 92, 58], [254, 494, 112, 58], [414, 494, 72, 58], [534, 494, 58, 58],
];

export default function HeroMap() {
  const [index, setIndex] = useState(0);
  const [auto, setAuto] = useState(true);
  const [paused, setPaused] = useState(false);
  const [visible, setVisible] = useState(true);
  const mapRef = useRef<HTMLDivElement>(null);
  const place = places[index];

  // Stop cycling once the map is scrolled away.
  useEffect(() => {
    if (!mapRef.current) return;
    const observer = new IntersectionObserver(([entry]) => setVisible(entry.isIntersecting));
    observer.observe(mapRef.current);
    return () => observer.disconnect();
  }, []);

  useEffect(() => {
    if (!auto || paused || !visible) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    const timer = window.setInterval(() => setIndex((i) => (i + 1) % places.length), 3800);
    return () => window.clearInterval(timer);
  }, [auto, paused, visible]);

  function choose(i: number) {
    setIndex(i);
    setAuto(false);
  }

  return (
    <div
      ref={mapRef}
      className="map"
      onMouseEnter={() => setPaused(true)}
      onMouseLeave={() => setPaused(false)}
      onFocus={() => setPaused(true)}
      onBlur={() => setPaused(false)}
    >
      <div className="needs" role="group" aria-label="What do you need today?">
        <span className="needs-label">I need</span>
        {places.map((p, i) => (
          <button
            key={p.id}
            type="button"
            className={i === index ? 'need active' : 'need'}
            aria-pressed={i === index}
            onClick={() => choose(i)}
          >
            {p.need}
          </button>
        ))}
      </div>

      <div className="map-stage">
        <svg viewBox="0 0 600 560" className="map-svg" aria-hidden="true">
          <defs>
            <linearGradient id="route" gradientUnits="userSpaceOnUse" x1="90" y1="90" x2="510" y2="470">
              <stop offset="0" stopColor="#12e8f2" />
              <stop offset=".5" stopColor="#2f7bff" />
              <stop offset="1" stopColor="#b34bff" />
            </linearGradient>
          </defs>
          {blocks.map(([x, y, w, h]) => (
            <rect key={`${x}-${y}`} x={x} y={y} width={w} height={h} rx="12" className="map-block" />
          ))}
          <rect x="254" y="254" width="112" height="92" rx="18" className="map-park" />
          <circle cx="282" cy="286" r="12" className="map-tree" />
          <circle cx="312" cy="312" r="17" className="map-tree" />
          <circle cx="340" cy="282" r="9" className="map-tree" />
          {/* Re-keyed so the line redraws each time the destination changes. */}
          <g key={place.id}>
            <path d={roundedPath(place.route)} className="route-glow" pathLength={1} />
            <path d={roundedPath(place.route)} className="route-line" pathLength={1} />
          </g>
          <circle cx={YOU[0]} cy={YOU[1]} r="12" className="you-pulse" />
          <circle cx={YOU[0]} cy={YOU[1]} r="10" className="you-dot" />
        </svg>

        <span className="you-label" style={{ left: `${(YOU[0] / 600) * 100}%`, top: `${(YOU[1] / 560) * 100}%` }}>
          You
        </span>

        {places.map((p, i) => {
          const [x, y] = p.route[p.route.length - 1];
          return (
            <button
              key={p.id}
              type="button"
              className={i === index ? 'shop-pin active' : 'shop-pin'}
              style={{ left: `${(x / 600) * 100}%`, top: `${(y / 560) * 100}%` }}
              aria-label={`Show the route to the ${p.name.toLowerCase()}`}
              onClick={() => choose(i)}
            >
              <img src={`/img/thumb/${p.image}.webp`} alt="" width={192} height={192} />
            </button>
          );
        })}
      </div>

      <div className="map-card" aria-live={auto ? 'off' : 'polite'}>
        <img src={`/img/thumb/${place.image}.webp`} alt="" width={192} height={192} />
        <div className="map-card-text">
          <strong>{place.name}</strong>
          <span>
            <i className="open-dot" /> Open now · {place.distance} · {place.walk}
          </span>
        </div>
        <span className="map-card-actions">
          <span className="mini-btn ghost" title="Chat">
            <Icon name="chat" size={18} />
          </span>
          <span className="mini-btn">{place.action}</span>
        </span>
      </div>
      <p className="map-note">Illustrative preview. Shops and distances depend on where you are.</p>
    </div>
  );
}
