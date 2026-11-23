import type { Metadata } from 'next';
import './globals.css';
export const metadata: Metadata = { title: { default: 'Gloxal — Find Nearby. Grow Everywhere.', template: '%s — Gloxal' }, description: 'A brighter way to discover the people, products and places around you.', metadataBase: new URL('https://gloxal.example') };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="en"><body>{children}</body></html>; }
