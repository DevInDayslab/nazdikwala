/**
 * Gloxal's own duotone icon set: a soft filled shape under a rounded stroke.
 * Drawn on a 24px grid and coloured with `currentColor`.
 */
const paths = {
  pin: [
    'M12 3a7 7 0 0 0-7 7c0 5 7 11 7 11s7-6 7-11a7 7 0 0 0-7-7Z',
    'M12 3a7 7 0 0 0-7 7c0 5 7 11 7 11s7-6 7-11a7 7 0 0 0-7-7ZM12 12.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5Z',
  ],
  bag: [
    'M5 8h14l-1 12H6L5 8Z',
    'M5 8h14l-1 12H6L5 8ZM9 10V7a3 3 0 0 1 6 0v3',
  ],
  calendar: [
    'M4 6h16v4H4z',
    'M5 6h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1ZM4 10h16M8 3.500v4M16 3.500v4M8.500 15l2.500 2 4.500-4',
  ],
  chat: [
    'M4 5h16v11H10l-5 4v-4H4z',
    'M4 5h16v11H10l-5 4v-4H4zM8.500 10.500h.01M12 10.500h.01M15.500 10.500h.01',
  ],
  ticket: [
    'M3 7h18v3a2 2 0 0 0 0 4v3H3v-3a2 2 0 0 0 0-4V7Z',
    'M3 7h18v3a2 2 0 0 0 0 4v3H3v-3a2 2 0 0 0 0-4V7ZM15 7v2M15 11v2M15 15v2',
  ],
  shield: [
    'M12 3 5 6v5c0 5 3 8 7 10 4-2 7-5 7-10V6l-7-3Z',
    'M12 3 5 6v5c0 5 3 8 7 10 4-2 7-5 7-10V6l-7-3ZM8.800 12l2.200 2.200 4.300-4.400',
  ],
  store: [
    'M4 4h16l1 5a3 3 0 0 1-6 0 3 3 0 0 1-6 0 3 3 0 0 1-6 0l1-5Z',
    'M4 4h16l1 5a3 3 0 0 1-6 0 3 3 0 0 1-6 0 3 3 0 0 1-6 0l1-5ZM5 12v8h14v-8M10 20v-4h4v4',
  ],
  bell: [
    'M6 16v-5a6 6 0 0 1 12 0v5l2 2H4l2-2Z',
    'M6 16v-5a6 6 0 0 1 12 0v5l2 2H4l2-2ZM10 21h4',
  ],
  megaphone: [
    'M4 10v4h4l9 5V5l-9 5H4Z',
    'M4 10v4h4l9 5V5l-9 5H4ZM8 14l1.500 6H12M20 9.500a4 4 0 0 1 0 5',
  ],
  monitor: ['M3 5h18v11H3z', 'M3 5h18v11H3zM9 20h6M12 16v4'],
  qr: [
    'M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4z',
    'M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h2v2h-2zM18 18h2v2h-2zM18 14h2M14 20v-1',
  ],
  search: ['M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14Z', 'M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14ZM16.500 16.500 21 21'],
  lock: ['M5 11h14v9H5z', 'M5 11h14v9H5zM8 11V8a4 4 0 0 1 8 0v3M12 15v2'],
  trash: ['M6 8h12l-1 12H7L6 8Z', 'M6 8h12l-1 12H7L6 8ZM4 8h16M9 8V4h6v4M10 12v4M14 12v4'],
  card: ['M3 6h18v4H3z', 'M3 6h18v12H3zM3 10h18M7 15h4'],
  eye: [
    'M12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6Z',
    'M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12ZM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6Z',
  ],
  mail: ['M4 6h16v12H4z', 'M4 6h16v12H4zM4 7l8 6 8-6'],
  arrow: ['', 'M5 12h14M13 6l6 6-6 6'],
  check: ['', 'M5 12.500 10 17l9-10'],
} as const;

export type IconName = keyof typeof paths;

export function Icon({ name, size = 22 }: { name: IconName; size?: number }) {
  const [fill, stroke] = paths[name];
  return (
    <svg
      className="icon"
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      aria-hidden="true"
      focusable="false"
    >
      {fill && <path d={fill} fill="currentColor" opacity=".22" />}
      <path
        d={stroke}
        stroke="currentColor"
        strokeWidth="1.7"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}
