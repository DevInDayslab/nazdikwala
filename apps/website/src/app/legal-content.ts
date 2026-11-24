// Legal documents for gloxal.vercel.app. Written from what the Gloxal customer
// and Gloxal Partner apps actually do (phone/Apple/Google sign-in, location,
// photos, chat with report + block, Razorpay payments, push notifications).
// Have counsel review before wider launch and add the registered entity name
// and address where marked in the summary notes.

export type LegalSection = { h: string; p?: string[]; ul?: string[] };
export type LegalDocData = {
  title: string;
  summary: string;
  updated: string;
  sections: LegalSection[];
};

export const SUPPORT_EMAIL = 'support@gloxal.com';
const UPDATED = 'November 24, 2026';

export const legalDocs: Record<string, LegalDocData> = {
  'privacy-policy': {
    title: 'Privacy Policy',
    summary:
      'What we collect when you use Gloxal, why we collect it, who we share it with, and the choices you have.',
    updated: UPDATED,
    sections: [
      {
        h: '1. Who we are',
        p: [
          'Gloxal ("Gloxal", "we", "us") operates the Gloxal app for customers, the Gloxal Partner app for shops and businesses, and this website (together, the "Services"). This policy explains how we handle personal data when you use them.',
          `Questions or requests about your data can be sent to ${SUPPORT_EMAIL}.`,
        ],
      },
      {
        h: '2. Information we collect',
        ul: [
          'Account details: your phone number, name, email address and, if you choose Sign in with Apple or Google, the identifier and the name and email they share with us.',
          'Shop details (Partner app): shop name, address, category, opening hours, storefront and product photos, and the products and prices you list.',
          'Location: your device location while you use the app, so we can show nearby shops, delivery times and local prices (customers) or place your shop accurately on the map (shops). We do not collect location in the background.',
          'Photos and camera: pictures you choose from your library or take with the camera, such as a profile photo, storefront image or a barcode or QR scan. We only access items you select.',
          'Orders and bookings: items, delivery addresses, order and booking history, delivery status and related support requests.',
          'Messages: chats between customers and shops, and any report or block you make.',
          'Payments: payment status, amounts and transaction references. Card, UPI and bank details are entered with our payment partner (Razorpay) and are not stored by Gloxal.',
          'Device and usage information: a push notification token, device model, operating system, app version and basic diagnostic information that helps us keep the app working.',
          'Website: details you type into the contact form, and standard server logs (IP address, browser type, pages requested).',
        ],
      },
      {
        h: '3. How we use information',
        ul: [
          'Create and secure your account, including sending one-time passwords by SMS.',
          'Show nearby shops and products, take and fulfil orders and bookings, and enable chat between customers and shops.',
          'Send notifications you have allowed, such as order updates and new messages.',
          'Process payments and settlements through our payment partner.',
          'Detect and prevent fraud, abuse and violations of our terms, and review reports and blocks.',
          'Provide support, communicate with you, and improve reliability and features.',
          'Comply with legal obligations and enforce our rights.',
        ],
      },
      {
        h: '4. Who we share information with',
        p: [
          'We do not sell your personal data, and we do not use it to track you across other companies’ apps and websites. We share information only as follows:',
        ],
        ul: [
          'With the shop or customer on the other side of an order, booking or chat, as needed to complete it (for example your name, delivery address and phone number so an order can be delivered).',
          'With service providers that process data on our behalf: cloud hosting and database providers, SMS/OTP delivery, push notification delivery (Google Firebase), payment processing (Razorpay), and sign-in providers (Apple, Google).',
          'With delivery partners where a delivery is arranged through Gloxal, limited to what is needed to deliver.',
          'When required by law or valid legal process, or to protect the rights, safety and security of users, Gloxal or the public.',
          'In connection with a merger, acquisition or sale of assets, with notice to you where required.',
        ],
      },
      {
        h: '5. Retention',
        p: [
          'We keep personal data for as long as your account is active and as needed to provide the Services. When you delete your account we delete or de-identify your personal data, except records we must keep for tax, accounting, fraud-prevention or legal reasons, which are kept without identifying details where possible. Backups are overwritten on a rolling basis.',
        ],
      },
      {
        h: '6. Your choices and rights',
        ul: [
          'Access and update: edit your profile and shop details in the app.',
          'Delete your account: customers can delete their account from Profile, and shops from the Store profile settings. Deletion permanently removes your account and personal data as described above.',
          'Permissions: you can turn off location, camera, photos, contacts and notifications in your device settings at any time. Some features will not work without them.',
          'Report and block: you can report or block another user or shop from any chat.',
          `Other requests: to ask for a copy of your data, correct it, or object to a use, email ${SUPPORT_EMAIL}. We will respond within a reasonable time and in line with applicable law, including India’s Digital Personal Data Protection Act, 2023.`,
        ],
      },
      {
        h: '7. Security',
        p: [
          'We use encryption in transit, access controls and monitoring to protect your data. No online service can be perfectly secure, so please keep your sign-in details safe and tell us if you suspect unauthorised access.',
        ],
      },
      {
        h: '8. Children',
        p: [
          'The Services are not directed to children under 13 and we do not knowingly collect their personal data. If you believe a child has given us personal data, contact us and we will delete it.',
        ],
      },
      {
        h: '9. Where your data is processed',
        p: [
          'Our providers may process data on servers in India and in other countries. Where data is transferred, we use providers that apply appropriate safeguards.',
        ],
      },
      {
        h: '10. Changes to this policy',
        p: [
          'We may update this policy as the Services change. We will post the new version here with a new “last updated” date and, for material changes, notify you in the app.',
        ],
      },
      {
        h: '11. Contact and grievances',
        p: [
          `For privacy questions, complaints or to reach our grievance contact, email ${SUPPORT_EMAIL}, or use the contact page on this site.`,
        ],
      },
    ],
  },

  'terms-and-conditions': {
    title: 'Terms & Conditions',
    summary:
      'The rules for using the Gloxal app and website as a customer, including orders, payments and community standards.',
    updated: UPDATED,
    sections: [
      {
        h: '1. Acceptance of these terms',
        p: [
          'By creating an account or using the Gloxal app or website you agree to these Terms & Conditions and to our Privacy Policy. If you do not agree, please do not use Gloxal.',
        ],
      },
      {
        h: '2. What Gloxal is',
        p: [
          'Gloxal is a marketplace that helps you discover nearby shops, products, services and events and connect with them. Shops are independent businesses. Unless we clearly state otherwise, the shop (not Gloxal) is the seller and is responsible for its products, prices, availability, quality and fulfilment.',
        ],
      },
      {
        h: '3. Your account',
        ul: [
          'You must provide accurate information and be legally able to enter a contract.',
          'You are responsible for activity on your account and for keeping your sign-in details secure.',
          'You can delete your account at any time from Profile in the app.',
        ],
      },
      {
        h: '4. Orders, prices and payments',
        ul: [
          'Prices, taxes, delivery charges and fees are shown before you confirm an order. A shop may cancel an order if an item is unavailable or a price was shown in error.',
          'Online payments are processed by our payment partner. You agree to pay for orders you place, using a payment method you are authorised to use.',
          'Cash or UPI-on-delivery options, where offered, are arranged directly with the shop.',
          'Refunds, returns and cancellations are described in our Refund & Cancellation Policy.',
        ],
      },
      {
        h: '5. Delivery and bookings',
        p: [
          'Delivery times are estimates. Delivery is described in our Delivery Policy. Bookings for services and dining are subject to the shop’s confirmation and its own rules.',
        ],
      },
      {
        h: '6. Community standards and zero tolerance',
        p: [
          'Gloxal has zero tolerance for objectionable content and abusive users. You must follow our Community Guidelines. In particular, you must not send or post content that is harassing, hateful, threatening, sexually explicit, fraudulent or illegal, or that infringes another person’s rights.',
        ],
        ul: [
          'You can report any chat, shop or listing, and block any user or shop, from inside the app.',
          'We review reports and act on them within 24 hours by removing offending content and, where appropriate, suspending or removing the user or shop.',
          'Blocking a user or shop removes the conversation from your account immediately and notifies us.',
        ],
      },
      {
        h: '7. Content you share',
        p: [
          'You keep ownership of the messages, photos and other content you share. You give Gloxal a non-exclusive licence to host, store and display that content as needed to operate and improve the Services. You are responsible for what you share and promise you have the right to share it.',
        ],
      },
      {
        h: '8. Acceptable use',
        ul: [
          'Do not misuse the Services, attempt to access them without authorisation, or interfere with their operation.',
          'Do not scrape, reverse engineer or resell the Services.',
          'Do not create accounts to evade a suspension or to harm others.',
        ],
      },
      {
        h: '9. Suspension and termination',
        p: [
          'We may suspend or end your access if you break these terms or the Community Guidelines, or if required by law. You may stop using Gloxal at any time.',
        ],
      },
      {
        h: '10. Disclaimers and limitation of liability',
        p: [
          'The Services are provided “as is” and “as available”. To the fullest extent permitted by law, Gloxal is not liable for indirect or consequential losses, or for the acts and omissions of shops, delivery partners or other users. Nothing in these terms limits liability that cannot be limited by law, or your rights as a consumer under applicable law.',
        ],
      },
      {
        h: '11. Governing law and disputes',
        p: [
          'These terms are governed by the laws of India. Subject to any rights you have under consumer protection law, the courts in India have jurisdiction over disputes. Please contact us first so we can try to resolve any concern informally.',
        ],
      },
      {
        h: '12. Changes',
        p: [
          'We may update these terms. We will post the new version with a new date and, for material changes, notify you in the app. Continued use after an update means you accept it.',
        ],
      },
      {
        h: '13. Contact',
        p: [`Questions about these terms: ${SUPPORT_EMAIL}.`],
      },
    ],
  },

  'vendor-terms': {
    title: 'Partner Terms',
    summary:
      'The terms for shops and businesses that list on Gloxal using the Gloxal Partner app.',
    updated: UPDATED,
    sections: [
      {
        h: '1. Acceptance',
        p: [
          'By creating a Gloxal Partner account or listing a shop on Gloxal you agree to these Partner Terms, the Terms & Conditions, the Community Guidelines and the Privacy Policy.',
        ],
      },
      {
        h: '2. Eligibility and your shop',
        ul: [
          'You must be authorised to represent the business and hold any licences, registrations and tax registrations it requires (for example GST and food licences where applicable).',
          'Information you provide about your shop, products, prices, stock, opening hours and delivery must be accurate and kept up to date.',
          'You may only list lawful products and services. Prohibited items include those that are illegal, counterfeit, unsafe or restricted by law.',
        ],
      },
      {
        h: '3. Orders and fulfilment',
        ul: [
          'You are the seller of record. You are responsible for the quality, safety, packaging, labelling and fulfilment of your products and services.',
          'Accept or reject orders promptly, keep customers informed, and fulfil accepted orders on time.',
          'Do not cancel accepted orders without a valid reason, and do not ask customers to pay outside Gloxal to avoid fees where an order was placed through Gloxal.',
        ],
      },
      {
        h: '4. Fees, payments and settlements',
        p: [
          'Applicable fees, commissions, taxes and settlement timelines are shown in the Partner app before you commit to them. Online payments are collected by our payment partner and settled to you after deductions described in the app. You are responsible for your own taxes.',
        ],
      },
      {
        h: '5. Advertising and promotion',
        p: [
          'Where Gloxal offers promotions or ads, campaign content must follow the Community Guidelines and applicable advertising rules. We may reject, pause or remove any campaign. Ad credits are used as described in the Partner app and are not refundable except where the law requires or we state otherwise.',
        ],
      },
      {
        h: '6. Customer data',
        p: [
          'You may use customer information (such as name, phone number and address) only to fulfil and support the related order or booking and as permitted by law. You must not sell it, use it for unrelated marketing, or share it with others.',
        ],
      },
      {
        h: '7. Community standards and zero tolerance',
        p: [
          'Gloxal has zero tolerance for objectionable content and abusive users. You must not send messages or publish listings, photos or ads that are harassing, hateful, threatening, sexually explicit, fraudulent or illegal, or use chat to spam or abuse customers.',
        ],
        ul: [
          'You can report and block any customer from a chat in the Partner app.',
          'We act on reports within 24 hours by removing the offending content and, where appropriate, suspending or removing the user or shop.',
        ],
      },
      {
        h: '8. Content licence',
        p: [
          'You keep ownership of your photos, listings and other content. You grant Gloxal a non-exclusive licence to host, display and promote that content within the Services.',
        ],
      },
      {
        h: '9. Suspension, termination and deletion',
        p: [
          'We may suspend or remove shops that break these terms or the law. You can delete your account at any time from Store profile settings in the Partner app; pending orders and settlements will be handled as described in the app first.',
        ],
      },
      {
        h: '10. Liability',
        p: [
          'To the fullest extent permitted by law, Gloxal is not liable for indirect or consequential losses, lost profits, or the acts of customers or delivery partners. You agree to compensate Gloxal for claims arising from your products, content or breach of these terms.',
        ],
      },
      {
        h: '11. Governing law and contact',
        p: [
          `These terms are governed by the laws of India. Questions: ${SUPPORT_EMAIL}.`,
        ],
      },
    ],
  },

  'refund-policy': {
    title: 'Refund & Cancellation Policy',
    summary: 'When you can cancel an order or booking and how refunds work.',
    updated: UPDATED,
    sections: [
      {
        h: '1. Overview',
        p: [
          'Because shops are independent sellers, cancellations and returns are handled between you and the shop, with Gloxal’s help. This policy explains the general rules.',
        ],
      },
      {
        h: '2. Cancelling an order',
        ul: [
          'You can request a cancellation from the order screen before the shop starts preparing or dispatching it.',
          'Once an order is being prepared or is out for delivery, the shop may decline the cancellation.',
          'A shop may cancel an order if an item is unavailable; you will be notified and refunded in full for any online payment.',
        ],
      },
      {
        h: '3. Wrong, damaged or missing items',
        p: [
          'If your order arrives wrong, damaged, spoiled or incomplete, report it from the order screen or at the time of delivery, with a photo where possible, as soon as you notice. The shop or Gloxal support will arrange a replacement, partial refund or full refund as appropriate. Perishable items must be reported promptly.',
        ],
      },
      {
        h: '4. Refunds',
        ul: [
          'Approved refunds for online payments are returned to the original payment method.',
          'After we or the shop approve a refund, it usually reaches you within 5–7 business days, depending on your bank or payment provider.',
          'Cash and pay-on-delivery refunds are settled directly with the shop.',
        ],
      },
      {
        h: '5. Bookings and event tickets',
        p: [
          'Cancellation windows for dining, service bookings and event tickets are set by the shop or organiser and shown at the time of booking. Unless stated otherwise, event tickets are non-refundable once issued, except if the event is cancelled.',
        ],
      },
      {
        h: '6. Disputes',
        p: [
          `If you cannot resolve an issue with a shop, report it in the app or write to ${SUPPORT_EMAIL} with your order number and we will review it.`,
        ],
      },
    ],
  },

  'delivery-policy': {
    title: 'Delivery Policy',
    summary: 'How delivery works, what affects timing and charges, and what to do if something goes wrong.',
    updated: UPDATED,
    sections: [
      {
        h: '1. How delivery works',
        p: [
          'Orders are fulfilled by the shop you order from, either through its own staff or through a delivery partner arranged via Gloxal. Where a shop offers pickup, you can choose it at checkout.',
        ],
      },
      {
        h: '2. Delivery areas and charges',
        ul: [
          'Each shop sets its own delivery radius, minimum order and delivery charge. These are shown before you confirm your order.',
          'Delivery is available only within the shop’s service area, based on the address you select.',
        ],
      },
      {
        h: '3. Delivery times',
        p: [
          'Delivery times shown in the app are estimates and can change with distance, preparation time, weather, traffic and demand. You can track an order’s status in the app.',
        ],
      },
      {
        h: '4. Receiving your order',
        ul: [
          'Please make sure your address and phone number are correct and that someone can receive the order.',
          'If we or the shop cannot reach you or deliver after reasonable attempts, the order may be cancelled and refunded according to the Refund & Cancellation Policy, less any non-refundable charges where permitted.',
          'Check your items on delivery and report any problem promptly.',
        ],
      },
      {
        h: '5. Contact',
        p: [`Delivery questions: ${SUPPORT_EMAIL}.`],
      },
    ],
  },

  'cookie-policy': {
    title: 'Cookie Policy',
    summary: 'How this website uses cookies and similar technologies.',
    updated: UPDATED,
    sections: [
      {
        h: '1. What this covers',
        p: [
          'This policy covers this website. The Gloxal mobile apps do not use browser cookies; how they handle data is described in the Privacy Policy.',
        ],
      },
      {
        h: '2. Cookies we use',
        p: [
          'This website does not set advertising or analytics cookies, and it does not track you across other sites. We do not currently set cookies that identify you.',
        ],
      },
      {
        h: '3. Third-party content',
        p: [
          'Pages load fonts from Google Fonts. When your browser requests a font, Google receives standard request information such as your IP address, under Google’s own privacy terms. If we add analytics or other third-party tools in future, we will update this policy and ask for consent where required.',
        ],
      },
      {
        h: '4. Your choices',
        p: [
          'You can block or delete cookies in your browser settings. Doing so will not affect your use of this website.',
        ],
      },
      { h: '5. Contact', p: [`Questions: ${SUPPORT_EMAIL}.`] },
    ],
  },

  'community-guidelines': {
    title: 'Community Guidelines',
    summary:
      'The standards for everyone who uses Gloxal. Zero tolerance for objectionable content and abusive users.',
    updated: UPDATED,
    sections: [
      {
        h: '1. Our standard',
        p: [
          'Gloxal works because neighbours and shops can trust each other. We have zero tolerance for objectionable content and abusive users.',
        ],
      },
      {
        h: '2. Not allowed',
        ul: [
          'Harassment, bullying, threats or hate speech.',
          'Sexually explicit or violent content, and any content that exploits or endangers children.',
          'Fraud, scams, fake listings, fake reviews or misleading prices.',
          'Illegal, counterfeit or unsafe goods and services.',
          'Spam, unsolicited promotion, or sharing someone’s personal information without permission.',
          'Impersonating another person or business, or evading a suspension.',
        ],
      },
      {
        h: '3. Report and block',
        ul: [
          'Report: open any chat in the app and use the report button, or use “Report an issue” on this website.',
          'Block: you can block a shop or customer from a chat. The conversation disappears from your account immediately and our team is notified.',
        ],
      },
      {
        h: '4. What we do',
        p: [
          'Our team reviews reports and acts on them within 24 hours. Depending on severity we may remove content, warn, suspend or permanently remove the user or shop, and we may report illegal activity to the authorities.',
        ],
      },
      {
        h: '5. Contact',
        p: [`To report something urgent, email ${SUPPORT_EMAIL}.`],
      },
    ],
  },
};
