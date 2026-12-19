'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useEffect, useState } from 'react';

const links = [
  { href: '/about', label: 'Why Gloxal' },
  { href: '/sell-on-gloxal', label: 'For shops' },
  { href: '/faq', label: 'FAQ' },
  { href: '/help', label: 'Help' },
];

export default function SiteHeader() {
  const [open, setOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  const pathname = usePathname();
  const close = () => setOpen(false);
  const current = (href: string) => (pathname?.replace(/\/$/, '') === href ? 'page' : undefined);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 12);
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && setOpen(false);
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open]);

  return (
    <header className={scrolled || open ? 'header scrolled' : 'header'}>
      <div className="header-bar">
        <Link href="/welcome" onClick={close} aria-label="Gloxal home" className="brand">
          <img src="/img/wordmark.webp" alt="Gloxal" width={480} height={161} />
        </Link>
        <nav className="nav" aria-label="Main">
          {links.map((l) => (
            <Link key={l.href} href={l.href} aria-current={current(l.href)}>
              {l.label}
            </Link>
          ))}
        </nav>
        <a className="header-login" href="/login/">
          Log in
        </a>
        <Link
          className="button small header-cta"
          href="/get-started"
          aria-current={current('/get-started')}
        >
          Get started
        </Link>
        <button
          type="button"
          className={open ? 'menu-toggle open' : 'menu-toggle'}
          aria-label={open ? 'Close menu' : 'Open menu'}
          aria-expanded={open}
          aria-controls="mobile-nav"
          onClick={() => setOpen((v) => !v)}
        >
          <span />
          <span />
        </button>
      </div>
      {open && (
        <nav id="mobile-nav" className="mobile-nav" aria-label="Mobile">
          {links.map((l) => (
            <Link key={l.href} href={l.href} onClick={close} aria-current={current(l.href)}>
              {l.label}
            </Link>
          ))}
          <a href="/">Shop near you</a>
          <a href="/login/">Log in</a>
          <Link className="button" href="/get-started" onClick={close}>
            Get started
          </Link>
        </nav>
      )}
    </header>
  );
}
