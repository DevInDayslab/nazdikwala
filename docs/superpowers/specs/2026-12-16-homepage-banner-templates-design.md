# Vendor homepage banners: templates and posters

## Intent
Vendors run ads in the customer Home top carousel. Every ad must look as good as
Gloxal's own slides, and the vendor sees the real result before submitting.

## Goals
- Template mode: preset layouts, 6 colours, own photo, text and button label.
- Poster mode: upload a finished artwork.
- Exact preview in the vendor app and in admin review.
- At most 3 paid slides, and always at least 1 Gloxal slide.

## Non-goals
Free colour picker, fonts, drag-and-drop editor, video banners, pricing or
auction changes, changes to the blue cards below the category row.

## Approaches
1. Templates only: consistent, but limited for brands with their own design.
2. Posters only: free, but quality varies.
3. Both, templates by default. **Chosen by the user.**

## Templates
Six designs on the shape of today's slides (1170 x 480). Visual reference:
`mockups/banner-templates.html`.

| Template | Look |
|---|---|
| Spotlight | Photo in a soft circle with rings and sparkles (a transparent PNG floats free) |
| Showcase | Large round photo bleeding off the right edge with an accent rim |
| Mega offer | Sunburst, very large offer figure, tilted photo card |
| Festive arch | Arched photo window, dotted pattern, kicker line |
| Coupon | Tear-off coupon card with photo and offer |
| Big word | Outlined giant word behind, slanted accent panel |

Colours (white text stays readable on all): teal `#0F766E`, orange `#C2410C`,
purple `#4C1D95`, navy, maroon `#9F1239`, blue `#1D4ED8`.
Second headline line is warm yellow, as today.

| Field | Limit | Used by |
|---|---|---|
| Headline line 1 | 16 | all except Mega offer |
| Headline line 2 | 16 | all except Mega offer |
| Offer figure ("50%", "₹100 OFF") | 8 | Mega offer, Coupon |
| Kicker | 18 | Mega offer, Festive arch |
| Supporting line | 32 | all, optional |
| Background word | 8 | Big word |
| Button label | 16, default "Visit shop" | all |
| Photo (square crop, 5 MB) | | all, required |

## Poster mode
- Crop fixed to 1170 x 480. No text or gradient is added over it.
- The header colour is taken from the poster's top edge at crop time and shown in
  the preview.

## Both modes
- The slide colour continues behind the header and tabs and blends while swiping.
- The app adds a small "Sponsored" chip; vendors cannot remove it.
- Tapping anywhere opens the shop, as today.

## Carousel order
Paid slides first (max 3), then Gloxal slides to make 4 in total:
1 ad + 3 Gloxal, 2 + 2, 3 + 1. No ads: unchanged from today.

## Data
- New nullable `design` JSON column on `ads`:
  `{ mode: "TEMPLATE" | "POSTER", templateId, color, line1, line2, offer, kicker, subline, word, cta }`
- Validated on the server: known template, colour format, length limits, and
  template colours limited to the six.
- `title` stays filled and `imageUrl` holds the finished banner image.
- Existing banners with no `design` render as they do now.

## Review and safety
- Every campaign is already approved by admin; posters need no separate step.
- Admin sees the banner preview before approving (see "How a banner is drawn").
- **Fix:** today a vendor can change the headline or image of a live ad without a
  new review. Changing the design, headline or image now returns it to pending.

## Vendor app flow
Homepage Banner → Template or Poster → template → colour → photo and text, with a
live preview pinned above (shown under a mock of the Home header and search bar)
→ budget and dates as today → submit.

## How a banner is drawn
The vendor app draws the template and, on submit, saves it as one 1170 x 480
image, which is what every screen then shows.

- Customer app: shows that image like today's slides, with no gradient or text
  over it. The slide colour comes from `design.color`.
- Vendor preview: the live template under a mock of the Home header, tabs and
  search bar, updating as they type and pick colours.
- Admin preview: the saved image inside the same mock, so it is the exact picture
  being approved. Shown in the list and full size before Approve or Reject.
- Vendors can also open the preview of any existing campaign.
- Replaces the earlier idea of a shared Flutter package: the admin panel is a web
  app and could not use it.
- Trade-off: text is part of the picture, so it does not follow the phone's text
  size (same as today's slides). Screen readers get the headline.
- Older customer app versions would write the headline over the image again, so
  designed banners are sent only to app versions that say they support them.

## States
Loading keeps today's placeholder. A photo that fails to load leaves the colour
and text in the vendor preview; elsewhere the slide colour shows.

## Calls made by the designer (change any)
- All vendors may upload posters, not only bigger brands.
- Button label is typed freely, within the limit.
- 4 slides in total.

## Verification
By hand in the simulator: each template and colour, long text, poster upload,
preview against the real Home, 1 to 3 ads. One short backend test for the
validation and the back-to-pending rule (it must not run against production).
