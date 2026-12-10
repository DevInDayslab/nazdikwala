'use client';

import { usePathname } from 'next/navigation';
import { useEffect } from 'react';

/**
 * Fades in `[data-reveal]` elements as they scroll into view. Content is only
 * hidden once this runs, so the page stays readable without JavaScript, and
 * anything already on screen is never hidden.
 */
export default function Reveal() {
  const pathname = usePathname();

  useEffect(() => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (!entry.isIntersecting) continue;
          entry.target.classList.add('in');
          observer.unobserve(entry.target);
        }
      },
      // Start just before an element scrolls in, so there is no blank band. The
      // large top margin also reveals anything jumped past by a link or a fast
      // flick, so it doesn't fade in again on the way back up.
      { rootMargin: '100000px 0px 120px 0px' },
    );
    document.querySelectorAll<HTMLElement>('[data-reveal]').forEach((el) => {
      if (el.getBoundingClientRect().top < window.innerHeight) return;
      el.classList.add('pending');
      observer.observe(el);
    });
    return () => observer.disconnect();
  }, [pathname]);

  return null;
}
