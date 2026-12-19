import { Figtree } from 'next/font/google';
import Image from 'next/image';
import Link from 'next/link';
import './(shop)/shop.css';

const figtree = Figtree({ subsets: ['latin'], variable: '--font-figtree' });
export const metadata = { title: 'Page not found | Gloxal' };

export default function GlobalNotFound() {
  return (
    <html lang="en-IN" className={figtree.variable}>
      <body className="flex min-h-dvh flex-col items-center justify-center gap-3 p-6 text-center">
        <Image src="/img/app/not_found.webp" alt="" width={200} height={200} />
        <h1 className="text-xl font-semibold">This page wandered off.</h1>
        <Link href="/" className="rounded-md bg-primary px-5 py-2.5 text-sm font-medium text-white">Back to home</Link>
      </body>
    </html>
  );
}
