'use client';

/* Back for every page below the main menu. A visitor who landed here from a link goes up a level instead. */
import { usePathname, useRouter } from 'next/navigation';
import { ArrowLeft } from 'lucide-react';
import { Button } from '@/components/ui/button';

const ROOTS = ['/', '/shops', '/explore', '/find', '/categories', '/services', '/food', '/buy-sell', '/jobs', '/events', '/account'];

const PARENTS: [string, string][] = [
  ['/shops/', '/shops/'],
  ['/buy-sell/', '/buy-sell/'],
  ['/orders/', '/orders/'],
  ['/posts/', '/explore/'],
  ['/checkout', '/cart/'],
];

export function BackButton() {
  const router = useRouter();
  const path = usePathname().replace(/(?!^)\/$/, '');
  if (ROOTS.includes(path)) return null;

  const back = () => {
    // Where supported, this is true only when the previous page is also on this site.
    const { navigation } = window as { navigation?: { canGoBack: boolean } };
    if (navigation?.canGoBack ?? window.history.length > 1) router.back();
    else router.push(PARENTS.find(([prefix]) => path.startsWith(prefix))?.[1] ?? '/');
  };

  return (
    <Button variant="ghost" size="sm" onClick={back} className="mb-2 -ml-2 h-9 gap-1.5 px-2 text-primary">
      <ArrowLeft aria-hidden />
      Back
    </Button>
  );
}
