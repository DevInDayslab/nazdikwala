'use client';

import { useEffect, useRef, useState } from 'react';
import { Icon } from './icons';

const steps = [
  {
    title: 'Open Gloxal',
    text: 'Sign in with your phone number, Apple or Google, then share your location. Your street shows up first.',
  },
  {
    title: 'Find what you need',
    text: 'Search or browse nearby shops, products, services and events. See distance, hours and what’s open now.',
  },
  {
    title: 'Order or book, then track it',
    text: 'Pay online or on delivery, chat with the shop and follow your order all the way to your door.',
  },
];

export function Screen({ step }: { step: number }) {
  if (step === 0) {
    return (
      <div className="screen screen-hello">
        <img src="/img/mark.webp" alt="" width={96} height={96} className="screen-mark" />
        <h4>Namaste 👋</h4>
        <p>Let’s see what’s around you.</p>
        <div className="screen-btn dark">Continue with phone</div>
        <div className="screen-btn">Continue with Apple</div>
        <div className="screen-btn">Continue with Google</div>
        <div className="screen-location">
          <Icon name="pin" size={18} /> Use my current location
        </div>
      </div>
    );
  }
  if (step === 1) {
    return (
      <div className="screen">
        <small className="screen-kicker">
          <Icon name="pin" size={14} /> Near you
        </small>
        <div className="screen-search">
          <Icon name="search" size={16} /> Search shops and products
        </div>
        <div className="screen-tags">
          <span className="on">Open now</span>
          <span>Delivery</span>
          <span>Pickup</span>
        </div>
        {[
          ['fruits-vegetables', 'Fresh vegetables', '0.3 km · Open'],
          ['cafe-beverages', 'Corner café', '0.5 km · Open'],
          ['tailoring-alterations', 'Tailor', '0.8 km · Open'],
          ['gifts-flowers', 'Flowers & gifts', '1.1 km · Open'],
        ].map(([img, name, meta]) => (
          <div className="screen-row" key={img}>
            <img src={`/img/thumb/${img}.webp`} alt="" width={192} height={192} />
            <div>
              <b>{name}</b>
              <small>{meta}</small>
            </div>
            <span className="screen-go">
              <Icon name="arrow" size={14} />
            </span>
          </div>
        ))}
      </div>
    );
  }
  return (
    <div className="screen">
      <small className="screen-kicker">
        <Icon name="bag" size={14} /> Your order
      </small>
      <h4>On the way</h4>
      <div className="screen-map">
        <svg viewBox="0 0 220 110" aria-hidden="true">
          <path d="M0 30H220M0 80H220M50 0V110M130 0V110M185 0V110" className="screen-street" />
          <path d="M20 80H118Q130 80 130 68V42Q130 30 142 30H200" className="screen-route" pathLength={1} />
          <circle cx="20" cy="80" r="6" fill="#17123f" />
          <circle cx="200" cy="30" r="7" fill="#ffb32c" stroke="#17123f" strokeWidth="2" />
        </svg>
      </div>
      <ol className="track">
        <li className="done">Order accepted</li>
        <li className="done">Packed by the shop</li>
        <li className="now">Out for delivery</li>
        <li>Delivered</li>
      </ol>
      <div className="screen-chat">
        <Icon name="chat" size={16} /> Chat with the shop
      </div>
    </div>
  );
}

export default function Journey() {
  const [active, setActive] = useState(0);
  const refs = useRef<(HTMLLIElement | null)[]>([]);

  useEffect(() => {
    // A step becomes active when it crosses the middle band of the viewport.
    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) setActive(Number((entry.target as HTMLElement).dataset.step));
        }
      },
      { rootMargin: '-45% 0px -45% 0px' },
    );
    refs.current.forEach((el) => el && observer.observe(el));
    return () => observer.disconnect();
  }, []);

  return (
    <div className="journey">
      <ol className="journey-steps">
        {steps.map((s, i) => (
          <li
            key={s.title}
            ref={(el) => {
              refs.current[i] = el;
            }}
            data-step={i}
            className={i === active ? 'journey-step active' : 'journey-step'}
          >
            <span className="journey-num">{`0${i + 1}`}</span>
            <h3>{s.title}</h3>
            <p>{s.text}</p>
            <div className="phone inline" aria-hidden="true">
              <Screen step={i} />
            </div>
          </li>
        ))}
      </ol>
      <div className="journey-sticky" aria-hidden="true">
        <div className="phone">
          {steps.map((s, i) => (
            <div key={s.title} className={i === active ? 'phone-layer on' : 'phone-layer'}>
              <Screen step={i} />
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
