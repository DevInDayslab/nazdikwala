# Gloxal customer app: UI refinement

Date: 2026-12-12. Branch: `feature/customer-ui-redesign`. App: `apps/customer-app`.

## Intent

The current design is good but not refined. Make it read as clean and clearly ranked as Blinkit, Instamart, Zepto, BigBasket and Zomato, while keeping Gloxal's navy, restrained orange and white surfaces. Their layouts are references; their artwork, fonts and brand colours are not copied.

## Goals

- A small, named type scale used everywhere.
- Product and shop cards that stay tidy with placeholder images.
- Rows that look complete with 4 items or with 10.
- Refined Home, Explore, Categories, Cart, Orders and Profile screens.

## Non-goals

- Backend, API, data model and business logic changes.
- New features, onboarding and login screens, vendor apps, website, dark mode.

## Approaches

1. **Foundation first (chosen).** Build the type scale and shared widgets, then do one screen at a time. Screens stay consistent; visible layout changes start a little later.
2. **Screen by screen.** Home improves sooner, but styles drift and need a second pass.

## Foundation

### Font

Switch Inter to **Figtree** through the existing `google_fonts` package. Check first that `₹` and Hindi text render well; if not, set a fallback family.

### Type scale

One `AppText` file. Sizes are design pixels at 390 width and keep the current responsive and text-scaling behaviour.

| Style | Size / weight | Used for |
|---|---|---|
| display | 24 / 800 | Screen titles |
| headline | 18 / 700 | Section titles, header location name |
| title | 15 / 600 | Card titles, shop names, list rows |
| body | 14 / 400 | Descriptions |
| label | 13 / 600 | Buttons, chips, tabs |
| caption | 12 / 500 | Secondary details, category names |
| price | 16 / 700 | Prices |

- Weight 800 is for screen titles only.
- Navy is for titles, prices and primary actions. Details use `textSecondary`.
- Orange is for "See all", discounts and the selected marker.
- Replace inline `GoogleFonts.inter` calls screen by screen. There are about 735; screens outside this scope get only the family change.

### Spacing and shape

Spacing steps 4, 8, 12, 16, 24. Screen edge 16. Card radius 16, tiles 12, buttons 12. Cards use a thin border and little or no shadow. Extend the existing `AppColors` and `AppResponsive`.

## Screens

### Home

- **Header:** location name (headline) on the first line, full address on one line below it with a chevron, built from the saved label, house number, street, city and pincode. Empty parts are skipped. With nothing saved it says "Choose location".
- **Carousel (as in Zomato):** a full-bleed hero that starts at the very top of the screen. The status bar, header, folder tabs and search sit on top of the slide, and the category row follows below. No side margin or card corners; dots at the bottom edge.
  - A top scrim keeps header text and status bar icons readable on any slide, including advertiser images.
  - Built-in slides are laid out so their text and art stay clear of the header area.
  - On scroll, the header and slide move away, and the search bar pins to the top on white with dark status bar icons.
  - While the slide is loading or missing, a plain navy background keeps the header readable.
- **Category row (Shop, Services, ...):** larger icons and labels. If the items fit the width, spread them evenly; otherwise scroll with part of the next item showing.
- **Folder tabs (Nearby Deals, ...):** see "Tab switching" below.
- **Product cards:** square image on a pale tile, Add or stepper overlapping the image's lower right, then price with struck MRP, discount, and name up to two lines. No fixed empty gap for short names.
- **Placeholder image:** one shared widget with a neutral pale tile and grey icon, replacing the saturated brown and blue blocks. Used for products and shops.

### Tab switching (Home, Explore, Categories)

Modelled on the secondary tabs in Blinkit's Gourmet section (Bestsellers, Vegetables & Fruits, Fresh Meat).

- **Shape:** wide folder tabs with the picture on the left and a two-line label on the right, about two and a half visible, scrolling horizontally. Fewer items that fit are spread evenly.
- **Motion:** the selected shape glides to the tapped tab (about 220 ms) and the row scrolls to keep it centred. The page under it changes in place with a short fade. Header and search do not move or reload.
- **Speed:** only the tab strip repaints during the glide, tab pictures are preloaded, and a visited tab keeps its content and scroll data so returning to it is instant. A skeleton shows only on first load.
- **Home content per tab:** Nearby Deals is today's feed with the hero carousel. Favourites shows saved shops in place. Global Search, Buy / Sell and Emergency Services show a "coming soon" panel in place instead of a snackbar. Without a carousel, the header sits on plain navy.

Today Home tabs never change selection (they open another screen or show a snackbar), and the Explore and Categories selection jumps with no animation.

### Explore

- Same fit-or-scroll rule and type style for the top tabs; icons at one consistent size.
- Remove the small round shop picture inside the large shop card, and the "Shop Now" button. The whole card opens the shop and shows a chevron.
- Section titles such as "New nearby" use headline.
- "New nearby" circles keep their place with the neutral placeholder.
- The search hint follows the selected tab (today "All" shows "Search Jobs").

### Categories

Four across, pale square tiles, centred caption labels up to two lines, grouped under headline titles.

### Cart and Orders

- The bottom **Cart tab becomes Orders**, on both the native and Flutter nav bars, and opens the existing orders screen.
- The cart opens from the floating "View Cart" bar, which must therefore show on every main tab while the cart has items. The cart screen gets a back button.
- **Cart:** compact shop row, smaller thumbnails and stepper, bill summary in its own card, Checkout button pinned at the bottom.
- **Orders:** compact order cards with shop, status, items, total and a reorder or track action where the app already supports it. Keeps loading, empty and error states.

### Profile

- **One identity card (as in Zomato):** avatar, name, phone and "Edit profile" on white on top, joined to a dark navy Premium strip below (crown, one line of text, chevron). Replaces the separate header and orange Premium cards.
- Keep the three stat tiles (Orders, Bookings, Saved) and remove the list rows that repeat them.
- Group the remaining rows into white cards on a pale grey background, each with a small heading and an orange marker bar. Rows are one line with a thin icon, current value where there is one, and a chevron.

## Order of work

1. Foundation: font, type scale, placeholder image.
2. Home.
3. Explore.
4. Categories.
5. Cart, Orders and the tab change.
6. Profile.

Each step ends with format, analyze, tests, simulator screenshots for review, then the next step.

## Done means

- No overflow or clipping at 360 and 430 widths and at 1.3x text size.
- Category and tab rows checked with 4, 5 and 8 or more items.
- Existing tests pass; tests that assert the old Cart tab or card buttons are updated.
- Screenshots of each screen are approved.

## Constraints

- The simulator talks to the production backend through `assets/config/device.json`. Do not place orders or create data while checking.
- Much of the current data is test content ("BB Reconcile Shop", "Product B"), so judge layout, not content.

## Left to the builder

Exact icon sizes, animation, and how widgets are split into files.
