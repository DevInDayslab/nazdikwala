/* The landing page's footer, for the shop pages. Its stylesheet can't be shared without restyling the shop. */
import { Mail } from 'lucide-react';
import { Bricolage_Grotesque } from 'next/font/google';
import { footerColumns } from '@/app/(marketing)/footer-links';
import { SUPPORT_EMAIL } from '@/app/(marketing)/legal-content';

const display = Bricolage_Grotesque({ subsets: ['latin'] });

export function SiteFooter() {
  return (
    <div className="bg-primary pt-12 pb-8 text-white/75 md:pt-20">
      <div className="page">
        <p className={`${display.className} text-[clamp(40px,7.6vw,96px)] leading-[0.98] font-bold tracking-tight text-white`}>
          Find nearby. <span className="inline-block text-brand">Grow everywhere.</span>
        </p>
        <div className="mt-10 grid grid-cols-2 gap-8 border-t border-white/10 pt-10 md:mt-16 md:grid-cols-3 lg:grid-cols-[1.6fr_repeat(3,1fr)]">
          <div className="col-span-full flex flex-col items-start gap-3 lg:col-span-1">
            <img src="/img/wordmark-light.webp" alt="Gloxal" width={480} height={161} className="h-auto w-40" />
            <p className="max-w-72 text-[15px]">The local layer for a more connected, more discoverable world.</p>
            <a href={`mailto:${SUPPORT_EMAIL}`} className="flex items-center gap-2 font-bold text-white">
              <Mail aria-hidden className="size-4" /> {SUPPORT_EMAIL}
            </a>
          </div>
          {footerColumns.map(([title, links]) => (
            <nav key={title} aria-label={title} className="flex flex-col items-start gap-3">
              <h2 className="text-xs font-bold tracking-[0.14em] text-brand uppercase">{title}</h2>
              {links.map(([href, text]) => (
                <a key={href} href={href} className="text-[15px] hover:text-white">{text}</a>
              ))}
            </nav>
          ))}
        </div>
        <div className="mt-12 flex flex-wrap justify-between gap-2 border-t border-white/10 pt-6 text-[13px] text-white/60">
          <span>© {new Date().getFullYear()} Gloxal. All rights reserved.</span>
          <span>
            Powered by{' '}
            <a href="https://www.devindays.com" target="_blank" rel="noopener" className="font-bold text-white underline underline-offset-4">
              DevInDays
            </a>
          </span>
        </div>
      </div>
    </div>
  );
}
