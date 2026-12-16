/// In-app legal documents. Keep in sync with the public website copy.
/// Contact address matches the existing support email used in the app.
abstract final class LegalContent {
  static const supportEmail = 'support@gloxal.com';
  static const supportUrl = 'https://www.gloxal.com/report-an-issue/';

  static const termsTitle = 'Terms & Conditions';
  static const privacyTitle = 'Privacy Policy';

  static const terms =
      '''
Last updated: November 2026

1. Acceptance of Terms
By creating an account or using Gloxal, you agree to these Terms and to our Privacy Policy. If you do not agree, do not use the app.

2. Marketplace Services
Gloxal connects buyers with local sellers. Product availability, pricing and delivery timelines are set by sellers unless stated otherwise.

3. Orders and Payments
Order totals, taxes and fees are confirmed at checkout. Payments for orders are processed by our payment partner. Refunds follow seller and platform policies.

4. Your Account
You must provide accurate information and keep your sign-in details safe. You can delete your account at any time from Profile.

5. Community Standards and Zero Tolerance
Gloxal has zero tolerance for objectionable content and abusive users. You must not send or post content that is harassing, hateful, threatening, sexually explicit, fraudulent, illegal or that infringes others' rights, and you must not misuse chat or other communication features.
- You can report a chat or a shop from inside the chat and block any shop or user at any time.
- Reports are reviewed by our team and we act on them within 24 hours by removing the offending content and, where appropriate, removing the offending user or shop from Gloxal.
- Blocking a user immediately removes their conversation from your account and notifies us.

6. Content You Share
You are responsible for messages, photos and other content you share. You grant Gloxal a licence to store and show that content only as needed to run the service.

7. Limitation of Liability
Gloxal is not liable for indirect damages arising from seller delays, product quality issues or third-party service interruptions beyond reasonable control.

8. Changes and Termination
We may update these Terms and may suspend accounts that break them. Continued use after an update means you accept it.

9. Contact
For support or to report a concern, use Help Center in the app or email $supportEmail.
''';

  static const privacy =
      '''
Last updated: November 2026

Gloxal ("we") respects your privacy. This policy explains what we collect, why, and the choices you have.

1. Information we collect
- Account details: phone number, name, email address and, if you sign in with Apple or Google, the identifier and name/email they share with us.
- Location: your approximate or precise location, only while you use the app, to show nearby shops, delivery times and local prices.
- Photos: a profile photo or pictures you choose to share. We only access photos you select, or take with the camera when you choose to.
- Orders and payments: items, delivery addresses, order history and payment status. Card, UPI and bank details are handled by our payment partner and are not stored by us.
- Messages: chats between you and shops, including any report or block you make.
- Device information: a push notification token and basic device and app version details.

2. How we use it
To run your account and orders, show nearby shops, deliver notifications you have enabled, prevent fraud and abuse, review reports, provide support and improve the app.

3. Sharing
We share information only with the shop you order from or message (for example your name, address and phone for delivery), with service providers who process data for us (hosting, SMS/OTP, push notifications, payments), when required by law, or to protect users and the platform. We do not sell your personal data and we do not track you across other companies' apps and websites.

4. Retention and deletion
We keep your data while your account is active. You can delete your account from Profile at any time; this removes your personal data, except records we must keep for tax, accounting or legal reasons, which are kept without identifying details where possible.

5. Your choices
You can turn off location, camera, photos and notifications in your device Settings, edit your profile, and report or block users in chat.

6. Security
We use encryption in transit and access controls, but no system is perfectly secure.

7. Children
Gloxal is not directed to children under 13 and we do not knowingly collect their data.

8. Contact
Questions or requests: $supportEmail.
''';
}
