/* Where the order has reached, as the app shows it. */
import { Check } from 'lucide-react';
import { cn } from '@/lib/utils';

const STAGE: Record<string, number> = { INITIATED: 0, PENDING_VENDOR_ACCEPTANCE: 0, CONFIRMED: 1, PACKING: 2, OUT_FOR_DELIVERY: 3, DELIVERED: 4, COMPLETED: 4 };

export function OrderSteps({ status, delivery }: { status: string; delivery: boolean }) {
  const current = STAGE[status];
  if (current === undefined) return null;
  const steps = [[0, 'Initiated'], [1, 'Confirmed'], [2, 'Packing'], ...(delivery ? [[3, 'Out for Delivery']] : []), [4, delivery ? 'Delivered' : 'Picked up']] as [number, string][];
  return (
    <ol aria-label="Order progress" className="flex">
      {steps.map(([stage, text], i) => {
        const done = stage < current || current === 4;
        const now = stage === current && !done;
        return (
          <li key={text} aria-current={now ? 'step' : undefined} className="relative flex min-w-0 flex-1 flex-col items-center gap-2 text-center">
            {i > 0 && <span aria-hidden className={cn('absolute right-1/2 top-[13px] h-0.5 w-full', stage <= current ? 'bg-success/40' : 'bg-border')} />}
            <span className={cn('relative flex size-7 items-center justify-center rounded-full border-2', done ? 'border-success bg-success text-white' : now ? 'border-primary bg-primary' : 'border-success bg-card')}>
              {done && <Check aria-hidden className="size-4" />}
            </span>
            <span className={cn('px-0.5 text-[11px] leading-tight sm:text-xs', now ? 'font-semibold text-primary' : 'text-muted-foreground')}>{text}</span>
          </li>
        );
      })}
    </ol>
  );
}
