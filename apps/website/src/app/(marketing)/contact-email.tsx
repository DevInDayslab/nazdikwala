'use client';

import { useState } from 'react';
import { Icon, type IconName } from './icons';
import { SUPPORT_EMAIL } from './legal-content';

type Topic = {
  id: string;
  icon: IconName;
  title: string;
  hint: string;
  subject: string;
  lines: string[];
};

const topics: Topic[] = [
  {
    id: 'general',
    icon: 'chat',
    title: 'General question',
    hint: 'Anything about Gloxal',
    subject: 'Gloxal: question',
    lines: ['My question:', '', '', 'Name:'],
  },
  {
    id: 'order',
    icon: 'bag',
    title: 'Order or delivery',
    hint: 'Missing items, refunds, delays',
    subject: 'Gloxal: help with an order',
    lines: ['Order number:', 'Shop name:', 'What went wrong:', '', '', 'Name:', 'Registered phone:'],
  },
  {
    id: 'shop',
    icon: 'store',
    title: 'List my shop',
    hint: 'Get set up as a seller',
    subject: 'Gloxal: list my shop',
    lines: ['Shop name:', 'Category:', 'Area and city:', 'Your name:', 'Phone:'],
  },
  {
    id: 'report',
    icon: 'shield',
    title: 'Report a problem',
    hint: 'Abuse, safety or something broken',
    subject: 'Gloxal: report a problem',
    lines: ['What happened:', '', '', 'Shop or user involved:', 'Date:', 'Registered phone:'],
  },
];

/** Pre-filled message links: the visitor's mail app, or Gmail in the browser. */
function links({ subject, lines }: Topic) {
  // Mail apps expect CRLF line breaks.
  const body = ['Hi Gloxal team,', '', ...lines].join('\r\n');
  const query = (params: [string, string][]) =>
    params.map(([k, v]) => `${k}=${encodeURIComponent(v)}`).join('&');
  return {
    mail: `mailto:${SUPPORT_EMAIL}?${query([['subject', subject], ['body', body]])}`,
    gmail: `https://mail.google.com/mail/?view=cm&fs=1&${query([
      ['to', SUPPORT_EMAIL],
      ['su', subject],
      ['body', body],
    ])}`,
  };
}

/** `first` moves one topic to the top, e.g. on the "Report an issue" page. */
export default function ContactEmail({ first }: { first?: string }) {
  const [copied, setCopied] = useState<'yes' | 'failed' | null>(null);
  const ordered = [...topics].sort((a, b) => Number(b.id === first) - Number(a.id === first));

  async function copy() {
    try {
      await navigator.clipboard.writeText(SUPPORT_EMAIL);
      setCopied('yes');
    } catch {
      setCopied('failed');
    }
  }

  return (
    <div className="mail-card">
      <h2>Email our team</h2>
      <p className="mail-lead">Pick a topic. Your message opens with a short template filled in.</p>
      <ul>
        {ordered.map((topic) => {
          const { mail, gmail } = links(topic);
          return (
            <li key={topic.id} className="mail-topic">
              <a className="mail-main" href={mail}>
                <span className="badge">
                  <Icon name={topic.icon} />
                </span>
                <span>
                  <b>{topic.title}</b>
                  <small>{topic.hint}</small>
                </span>
              </a>
              <a
                className="mail-gmail"
                href={gmail}
                target="_blank"
                rel="noopener noreferrer"
                aria-label={`${topic.title}: write in Gmail`}
              >
                Gmail
              </a>
            </li>
          );
        })}
      </ul>
      <div className="mail-address">
        <span>
          <small>Or write to us at</small>
          <a className="link" href={`mailto:${SUPPORT_EMAIL}`}>
            {SUPPORT_EMAIL}
          </a>
        </span>
        <button type="button" className="button outline small" onClick={() => void copy()}>
          {copied === 'yes' ? 'Copied' : 'Copy address'}
        </button>
      </div>
      <p className="mail-status" role="status">
        {copied === 'failed' ? 'Couldn’t copy. Select the address above instead.' : ''}
      </p>
    </div>
  );
}
