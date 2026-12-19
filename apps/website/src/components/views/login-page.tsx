'use client';

import Image from 'next/image';
import { useRouter } from 'next/navigation';
import { useEffect } from 'react';
import { useAuth } from '@/lib/auth';
import { LoginForm } from '../shop/login-dialog';

export default function LoginPageView() {
  const router = useRouter();
  const { signedIn } = useAuth();
  useEffect(() => {
    if (signedIn) router.replace('/');
  }, [signedIn, router]);
  return (
    <div className="surface mx-auto flex max-w-sm flex-col gap-6 px-4 py-6 sm:mt-4 sm:p-8">
      <div className="flex flex-col items-center gap-2 text-center">
        <Image src="/img/mark.webp" alt="" width={56} height={56} />
        <h1 className="title-page">Log in to Gloxal</h1>
      </div>
      <LoginForm />
    </div>
  );
}
