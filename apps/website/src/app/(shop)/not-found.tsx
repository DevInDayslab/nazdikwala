import Link from 'next/link';
import { Button } from '@/components/ui/button';
import { Empty } from '@/components/shop/bits';

export default function NotFound() {
  return <Empty title="We couldn’t find that" text="It may have been removed, or the link is wrong." action={<Button asChild><Link href="/">Back to home</Link></Button>} />;
}
