'use client';

import Link from 'next/link';
import { useState } from 'react';

const links = [
  { href: '/about', label: 'Why Gloxal' },
  { href: '/sell-on-gloxal', label: 'For businesses' },
  { href: '/faq', label: 'FAQ' },
  { href: '/help', label: 'Help' },
];

export default function SiteHeader() {
  const [open, setOpen] = useState(false);
  const close = () => setOpen(false);

  return (
    <header className="header-wrap">
      <div className="header shell">
        <Link href="/" onClick={close} aria-label="Gloxal home">
          <img className="logo" src="/gloxal-logo.jpeg" alt="Gloxal" />
        </Link>
        <nav className="nav" aria-label="Main">
          {links.map((l) => (
            <Link key={l.href} href={l.href}>
              {l.label}
            </Link>
          ))}
          <Link className="button" href="/contact">
            Talk to us
          </Link>
        </nav>
        <button
          type="button"
          className="mobile-menu"
          aria-label={open ? 'Close menu' : 'Open menu'}
          aria-expanded={open}
          aria-controls="mobile-nav"
          onClick={() => setOpen((v) => !v)}
        >
          {open ? '✕' : '☰'}
        </button>
      </div>
      {open && (
        <nav id="mobile-nav" className="mobile-nav shell" aria-label="Mobile">
          {links.map((l) => (
            <Link key={l.href} href={l.href} onClick={close}>
              {l.label}
            </Link>
          ))}
          <Link className="button" href="/contact" onClick={close}>
            Talk to us
          </Link>
        </nav>
      )}
    </header>
  );
}
