'use client';

import Image from 'next/image';
import { useEffect, useRef, useState } from 'react';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { CAPTCHA_ID, loadScript, prepare, resendCode, sendCode, usesMsg91, verifyCode, type Session } from '@/lib/otp';

const GOOGLE_ID = process.env.NEXT_PUBLIC_GOOGLE_CLIENT_ID;

type Gsi = {
  initialize: (o: { client_id: string; callback: (r: { credential: string }) => void }) => void;
  renderButton: (el: HTMLElement, o: Record<string, unknown>) => void;
};

function GoogleButton({ onSession, onError }: { onSession: (s: Session) => void; onError: (m: string) => void }) {
  const ref = useRef<HTMLDivElement>(null);
  const handlers = useRef({ onSession, onError });
  useEffect(() => {
    handlers.current = { onSession, onError };
  });
  useEffect(() => {
    loadScript('https://accounts.google.com/gsi/client')
      .then(() => {
        const id = (window as unknown as { google: { accounts: { id: Gsi } } }).google.accounts.id;
        id.initialize({
          client_id: GOOGLE_ID!,
          callback: ({ credential }) =>
            api<Session>('/auth/google', { method: 'POST', body: { idToken: credential } })
              .then((s) => handlers.current.onSession(s))
              .catch((e: Error) => handlers.current.onError(e.message)),
        });
        if (ref.current) id.renderButton(ref.current, { theme: 'outline', size: 'large', width: 303, text: 'continue_with' });
      })
      .catch(() => {});
  }, []);
  return <div ref={ref} className="flex min-h-11 justify-center" />;
}

/** Six boxes drawn under one real input, so paste, backspace and SMS autofill work as usual. */
function OtpInput({ value, onChange }: { value: string; onChange: (code: string) => void }) {
  return (
    <span className="relative block">
      <input
        autoFocus
        inputMode="numeric"
        autoComplete="one-time-code"
        maxLength={6}
        value={value}
        onChange={(e) => onChange(e.target.value.replace(/\D/g, '').slice(0, 6))}
        className="peer absolute inset-0 z-10 size-full cursor-text opacity-0"
      />
      <span aria-hidden className="group grid grid-cols-6 gap-2 peer-focus:[&>[data-next]]:border-primary peer-focus:[&>[data-next]]:ring-2 peer-focus:[&>[data-next]]:ring-primary/20">
        {Array.from({ length: 6 }, (_, i) => (
          <span
            key={i}
            data-next={i === Math.min(value.length, 5) || undefined}
            className="flex h-12 items-center justify-center rounded-md border bg-card text-lg font-semibold text-primary"
          >
            {value[i]}
          </span>
        ))}
      </span>
    </span>
  );
}

export function LoginForm() {
  const { signIn } = useAuth();
  const [phone, setPhone] = useState('');
  const [otp, setOtp] = useState('');
  const [sent, setSent] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    prepare().catch((e: Error) => setError(e.message));
  }, []);

  const run = async (work: () => Promise<void>) => {
    setBusy(true);
    setError(null);
    try {
      await work();
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  };

  const submit = (event: React.FormEvent) => {
    event.preventDefault();
    run(async () => {
      if (!sent) {
        await sendCode(phone);
        setSent(true);
      } else signIn(await verifyCode(phone, otp));
    });
  };

  return (
    // The security check is a fixed 303px wide, so every control shares that width and edge.
    <div className="mx-auto flex w-full min-w-0 max-w-[303px] flex-col gap-4">
      <form onSubmit={submit} className="flex min-w-0 flex-col gap-4">
        {!sent ? (
          <label className="flex flex-col gap-2 text-sm font-medium">
            Mobile number
            <span className="flex h-12 overflow-hidden rounded-md border border-input bg-card focus-within:border-ring focus-within:ring-[3px] focus-within:ring-ring/50">
              <span className="flex items-center border-r bg-muted px-4 text-base text-muted-foreground">+91</span>
              <Input
                autoFocus
                inputMode="numeric"
                autoComplete="tel-national"
                className="h-full rounded-none border-0 text-base shadow-none focus-visible:ring-0 md:text-base"
                placeholder="10-digit number"
                value={phone}
                onChange={(e) => setPhone(e.target.value.replace(/\D/g, '').slice(0, 10))}
              />
            </span>
          </label>
        ) : (
          <div className="flex flex-col gap-3">
            <label className="flex flex-col gap-3 text-sm">
              <span className="text-center text-muted-foreground">
                Enter the 6-digit code sent to <span className="whitespace-nowrap font-semibold text-foreground">+91 {phone}</span>
              </span>
              <OtpInput value={otp} onChange={setOtp} />
            </label>
            <div className="flex justify-between text-sm">
              <button type="button" className="text-muted-foreground hover:underline" onClick={() => { setSent(false); setOtp(''); setError(null); }}>
                Change number
              </button>
              <button type="button" className="font-medium text-primary hover:underline disabled:opacity-50" disabled={busy} onClick={() => run(() => resendCode(phone))}>
                Resend code
              </button>
            </div>
          </div>
        )}
        {/* Scaled down on the narrowest phones, where 303px does not fit. */}
        {usesMsg91 && <div id={CAPTCHA_ID} className="flex min-h-[78px] min-w-0 justify-center max-[359px]:*:origin-top max-[359px]:*:scale-[0.88]" />}
        {error && <p role="alert" className="text-center text-sm text-destructive">{error}</p>}
        <Button type="submit" className="h-12 w-full" disabled={busy || (sent ? otp.length !== 6 : phone.length !== 10)}>
          {busy ? 'Please wait…' : sent ? 'Verify and continue' : 'Send code'}
        </Button>
      </form>
      {GOOGLE_ID && !sent && (
        <>
          <p className="text-center text-xs text-muted-foreground">or</p>
          <GoogleButton onSession={signIn} onError={setError} />
        </>
      )}
      <p className="text-center text-xs text-muted-foreground">
        By continuing you agree to our <a className="underline" href="/terms-and-conditions/">Terms</a> and{' '}
        <a className="underline" href="/privacy-policy/">Privacy Policy</a>.
      </p>
    </div>
  );
}

export default function LoginDialog() {
  const { loginOpen, setLoginOpen } = useAuth();
  return (
    <Dialog open={loginOpen} onOpenChange={setLoginOpen}>
      {/* The security check's puzzle opens outside the dialog; clicking it must not close this. */}
      <DialogContent className="max-h-[90dvh] max-w-[calc(100%-1.5rem)] overflow-x-hidden overflow-y-auto rounded-2xl px-3 sm:max-w-sm sm:px-6" onInteractOutside={(e) => e.preventDefault()}>
        <DialogHeader className="items-center">
          <Image src="/img/mark.webp" alt="" width={56} height={56} />
          <DialogTitle>Log in to Gloxal</DialogTitle>
          <DialogDescription>To order, book and chat with local shops.</DialogDescription>
        </DialogHeader>
        <LoginForm />
      </DialogContent>
    </Dialog>
  );
}
