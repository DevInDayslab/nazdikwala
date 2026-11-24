'use client';

import { useState } from 'react';
import { SUPPORT_EMAIL } from './legal-content';

type Props = { topic?: string };

/**
 * Static site, so there is no server to post to. Submitting opens the visitor's
 * email app with the message pre-filled and addressed to support.
 */
export default function ContactForm({ topic = 'General enquiry' }: Props) {
  const [sent, setSent] = useState(false);

  function onSubmit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const data = new FormData(e.currentTarget);
    const name = String(data.get('name') ?? '');
    const email = String(data.get('email') ?? '');
    const message = String(data.get('message') ?? '');
    const subject = encodeURIComponent(`${topic} — ${name}`);
    const body = encodeURIComponent(`${message}\n\n— ${name} (${email})`);
    window.location.href = `mailto:${SUPPORT_EMAIL}?subject=${subject}&body=${body}`;
    setSent(true);
  }

  return (
    <form className="form" onSubmit={onSubmit}>
      <label>
        Name
        <input className="input" name="name" required placeholder="Your name" autoComplete="name" />
      </label>
      <label>
        Email
        <input
          className="input"
          name="email"
          type="email"
          required
          placeholder="you@example.com"
          autoComplete="email"
        />
      </label>
      <label>
        Message
        <textarea className="input textarea" name="message" required placeholder="How can we help?" />
      </label>
      <button className="button" type="submit">
        Send message
      </button>
      <p className="muted form-note">
        {sent
          ? `Your email app should open with the message ready to send. If it didn’t, write to ${SUPPORT_EMAIL}.`
          : `This opens your email app addressed to ${SUPPORT_EMAIL}. You can also write to us directly.`}
      </p>
    </form>
  );
}
