# Customer App UI Refinement Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the customer app a clear type hierarchy and refined Home, Explore, Categories, Cart, Orders and Profile screens.

**Architecture:** First add shared pieces (Figtree and `AppText`, a neutral image placeholder, a fit-or-scroll row), then rework one screen per task on top of them. Providers, repositories and models stay as they are; only presentation and tab routing change.

**Tech Stack:** Flutter, Riverpod, go_router, google_fonts, cupertino_native (iOS tab bar).

**Spec:** `docs/superpowers/specs/2026-12-12-customer-ui-refinement-design.md`

All paths below are relative to `apps/customer-app/`.

## Global Constraints

- Type scale at 390 width, always through `r.sp`: display 24/800, headline 18/700, title 15/600, body 14/400, label 13/600, caption 12/500, price 16/700.
- Weight 800 is for screen titles only.
- Navy for titles, prices and primary actions; `textSecondary` for details; orange for "See all", discounts and the selected marker.
- Spacing steps 4, 8, 12, 16, 24. Screen edge 16. Card radius 16, tiles 12, buttons 12. Thin border, little or no shadow.
- No backend, API, data model or business logic changes. No new dependencies.
- Keep loading, empty, error and success states.
- No overflow or clipping at widths 360 and 430 and at 1.3x text size.
- The simulator talks to the **production** backend: do not place orders, book, message or edit the profile while checking.

**Every task ends with these checks, then a commit:**

1. `dart format lib test`
2. `flutter analyze` → no errors, and no more than the 21 existing warnings/infos.
3. `flutter test` → no new failures. Baseline before this plan: 318 pass, 5 fail (`product_detail_screen_test`, `shop_catalogue_test` view cart, `shop_detail_screen_test`, two in `wishlist_screen_test`).
4. Run on the iPhone 17 simulator with `--dart-define-from-file=.env`, screenshot the changed screens, show them to the user and wait for their OK.

## Review Focus

- A very long or partly empty address (no house number, no pincode): one line with ellipsis, no stray commas. (Task 4)
- 1.3x text size on the Home hero, category row and product cards: nothing clipped or overlapping. (Tasks 3, 5, 6)
- An advertiser banner that is nearly white, or fails to load: header text and status bar stay readable. (Task 5)
- A cart with items from two or more shops: every shop can still be checked out. (Task 10)
- Explore with zero or one shop nearby: no empty gaps or broken rows. (Task 7)

---

### Task 1: Font and type scale

**Files:**
- Create: `lib/core/theme/app_text.dart`, `test/app_text_test.dart`
- Modify: `lib/core/theme/app_theme.dart`, `lib/core/theme/app_colors.dart`, every file using `GoogleFonts.inter`

**Interfaces — produces:**
- `abstract final class AppText` with `static TextStyle display/headline/title/body/label/caption/price(BuildContext context, {Color? color})`
- `AppColors.tile = Color(0xFFF3F4F8)`, `AppColors.pageTint = Color(0xFFF5F6FA)`

- [ ] **Step 1: Write the failing test.** Pump a 390x844 `MaterialApp` with a `Builder` and assert for each style the size and weight from Global Constraints, for example `AppText.display(c).fontSize == 24`, `.fontWeight == FontWeight.w800`; `AppText.caption(c).color == AppColors.textSecondary`; `AppText.title(c).color == AppColors.navy`; `AppText.headline(c).fontFamily` contains `Figtree`.
- [ ] **Step 2:** `flutter test test/app_text_test.dart` → FAIL (`app_text.dart` missing).
- [ ] **Step 3: Implement** `AppText` with `GoogleFonts.figtree`. Default colours: navy for display, headline, title, price; `textPrimary` for body and label; `textSecondary` for caption. Line height 1.25 (body 1.4).
- [ ] **Step 4: Switch the family everywhere.** `GoogleFonts.interTextTheme()` → `figtreeTextTheme()`, and replace `GoogleFonts.inter(` with `GoogleFonts.figtree(` across `lib/`. `grep -r "GoogleFonts.inter" lib` must print nothing.
- [ ] **Step 5: Check glyphs** on the simulator: `₹` on a price and Hindi text in the search field. If either shows as boxes, add `fontFamilyFallback: ['Noto Sans', 'Noto Sans Devanagari']` in `AppText` and the theme.
- [ ] **Step 6:** Task checks, then commit `feat(customer-app): Figtree font and named type scale`.

### Task 2: Neutral image placeholder

**Files:**
- Modify: `lib/features/home/presentation/widgets/home_card_image.dart`
- Create: `test/home_card_image_test.dart`

**Interfaces — produces:** `HomeCardImage` keeps its constructor (`imageColor` stays so callers are untouched). Its placeholder paints `AppColors.tile` with the icon in `AppColors.textMuted` at 0.36 of the short side.

- [ ] **Step 1: Failing test:** pump `HomeCardImage(width: 100, height: 100, imageColor: Colors.brown, placeholderIcon: LucideIcons.package)` and expect a `Container` coloured `AppColors.tile`, and the `Icon` colour `AppColors.textMuted`.
- [ ] **Step 2:** Run it → FAIL (colour is brown).
- [ ] **Step 3:** Change `_Placeholder` only.
- [ ] **Step 4:** Task checks. On Explore and Home, confirm no saturated blocks remain; if a shop avatar elsewhere paints `imageColor` itself, point it at `AppColors.tile` too.
- [ ] **Step 5:** Commit `feat(customer-app): neutral image placeholders`.

### Task 3: Fit-or-scroll rows (category row and folder tabs)

**Files:**
- Create: `lib/core/widgets/fit_or_scroll.dart`, `test/fit_or_scroll_test.dart`
- Modify: `home_category_row.dart`, `home_folder_tabs.dart` (both in `lib/features/home/presentation/widgets/`), `lib/features/search/presentation/widgets/explore_header.dart`

**Interfaces — produces:**
- `double fitOrScrollItemWidth({required double available, required int count, required double minItemWidth, double gap = 0})`
- `HomeFolderTabsPanel.tabHeight` (public, `100.0`)

- [ ] **Step 1: Failing tests** (`available: 358, minItemWidth: 72, gap: 8` unless stated):

```dart
expect(width(count: 4), 83.5);                 // spreads evenly
expect(width(count: 4, available: 326), 75.5); // still fits
expect(width(count: 5), closeTo(72.4, 0.1));   // 392 > 358, so it scrolls
expect(width(count: 10), closeTo(72.4, 0.1));  // 4 whole items + half of the next
expect(width(count: 0), 0);
```

- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3: Implement.** If `count*min + (count-1)*gap <= available`, return `(available - (count-1)*gap) / count`. Otherwise `visible = ((available - min/2) / (min + gap)).floor()` (at least 1) and return `(available - visible*gap) / (visible + 0.5)`.
- [ ] **Step 4: Category row.** Use the function with `minItemWidth: r.rw(64)`, gap `r.rw(8)`, side padding 16. Give `itemSizeFor` and `heightFor` an optional `int count = 7`. Labels use `AppText.caption` in navy, w600 when selected.
- [ ] **Step 5: Folder tabs, shape.** Picture (32px) left, label (12/600, max 2 lines) right. Use the width function with `minItemWidth: r.rw(140)`; the painter and row sit in a horizontal `SingleChildScrollView` of width `itemWidth * tabs.length`. The navy panel below stays full width. `HomeFolderTabsPanel.tabHeight` becomes `68.0`, and `explore_header.dart` uses it in `maxExtentFor`.
- [ ] **Step 5b: Folder tabs, motion.** The panel becomes stateful with an `AnimationController` (220ms, `Curves.easeOutCubic`). `_FolderTabsPainter` takes `Animation<double> position` (a fractional tab index) and passes it as `repaint:`, inside a `RepaintBoundary`. When `selectedIndex` changes, animate the position and scroll the tab to the centre. Precache tab assets in `didChangeDependencies`.
- [ ] **Step 5c: Failing test first:** pump the panel with `selectedIndex: 0`, rebuild with `2`, pump 110ms and expect the painter's position strictly between 0 and 2; after `pumpAndSettle` it is 2 and tab 2 is fully visible.
- [ ] **Step 6: Widget test:** at 390 wide, a row of 4 items fills the width (last item's right edge within 1px of 374); a row of 10 is scrollable and shows part of the next item.
- [ ] **Step 7:** Task checks, with 4, 5 and 8+ items (temporarily trim or extend the lists, then restore). Commit `feat(customer-app): category row and tabs fit or scroll`.

### Task 4: Full address header

**Files:**
- Create: `lib/features/home/presentation/home_address.dart`, `test/home_address_test.dart`
- Modify: `lib/features/home/presentation/widgets/home_header.dart`

**Interfaces — produces:**
- `String homeLocationName(OnboardingState s)` and `String homeAddressLine(OnboardingState s)`
- `HomeTopBar({VoidCallback? onLocationTap, bool onHero = false})` and `static double HomeTopBar.heightFor(BuildContext context)`

- [ ] **Step 1: Failing tests:**
  - `addressLabel: 'Home', houseNumber: 'RC 228', street: 'Subhash Park', city: 'Noida', pincode: '201309'` with coordinates → name `Home`, line `RC 228, Subhash Park, Noida, 201309`.
  - Only `city: 'Bhopal'`, no label → name `Bhopal`, line `Bhopal`.
  - `street: 'Indrapuri', addressLabel: 'Indrapuri', city: '', pincode: ''` → line `Indrapuri`.
  - Nothing set → name `Choose location`, line empty.
  - Widget: a 120-character street with empty house number and pincode renders on one line at 360 wide with no exception and no `, ,`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3: Implement.** Name: `addressLabel`, else `city`, else `Choose location`. Line: non-empty trimmed parts of house number, street, city, pincode, duplicates removed, joined with `, `.
- [ ] **Step 4: Header.** Replace "Exploring at" + city with name (`headline`) + chevron over the line (`caption`, `maxLines: 1`, ellipsis; hidden when empty). With `onHero`, text, chevron and divider are white. Keep `Key('home-location-button')`.
- [ ] **Step 5:** Task checks. Commit `feat(customer-app): full address in the home header`.

### Task 5: Edge-to-edge hero carousel

**Files:**
- Create: `lib/features/home/presentation/widgets/home_hero.dart`, `lib/features/home/presentation/widgets/home_banner_source.dart`, `test/home_hero_test.dart`
- Modify: `home_screen.dart`, `home_sponsored_banner.dart`, `home_discovery_feed.dart`, `home_feed_section.dart`, `home_search_bar.dart` (only if it needs a fixed height)

**Interfaces:**
- Consumes: `HomeTopBar(onHero: true)`, `HomeTopBar.heightFor`, `HomeFolderTabsPanel.tabHeight`
- Produces:
  - `({List<HomeSponsoredBannerData> banners, bool isLoading}) watchHomeBanners(WidgetRef ref, {void Function(AdPlacement)? onAdTap})` — the logic now in `HomeDiscoveryFeed`, moved unchanged
  - `HomeSponsoredBanner({required banners, bool isLoading = false, required double headerInset, required double contentHeight})`
  - `HomeHeroDelegate extends SliverPersistentHeaderDelegate` taking top padding, the banner, the header, the tabs and the search widget

- [ ] **Step 1: Failing test:** pump `HomeScreen` as the existing home tests do, at 390x844. At rest: `home-location-button` and one `TextField` are present and the `PageView`'s top is 0. After scrolling 600px up: the `TextField` is still visible within 80px of the top, and `home-location-button` is not hit-testable. Second case: a banner whose image URL fails to load still paints the navy background and the top scrim.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3: Carousel.** Remove the side padding, rounded clip, shadow and the dots below. Height is `headerInset + contentHeight` (`contentHeight = r.rw(150)`); slide content sits in the bottom `contentHeight`; dots overlay the bottom edge in white. Add a top-to-transparent black scrim (0.55 → 0) over `headerInset`. Loading and missing states show plain `AppColors.navy`. Keep auto-play, looping and impression tracking.
- [ ] **Step 4: Built-in slides** get deep gradients with white text and a white button with navy label: discover `0xFF12184A → 0xFF2D3480`, late night `0xFF3B1F4E → 0xFF12184A`, services `0xFF0F4C5C → 0xFF12184A`.
- [ ] **Step 5: Delegate.** Layers back to front: banner, header + tabs (translate up by `shrinkOffset`), a white backdrop fading in over the last 40% of the collapse, then the search bar at `max(topPadding + 8, restingTop - shrinkOffset)`. There is exactly one search field, and it keeps the existing `LayerLink`. `AnnotatedRegion` uses light status bar icons until collapsed, then dark.
- [ ] **Step 6: Home screen** uses the delegate as a pinned `SliverPersistentHeader` and drops the top `SafeArea`. Pull-to-refresh and the search overlay keep working; set the `RefreshIndicator` `edgeOffset` to the top padding.
- [ ] **Step 7:** Task checks, including a light advertiser image (override the provider in a temporary run) and 1.3x text. Commit `feat(customer-app): edge-to-edge home hero`.

### Task 5A: Home tabs switch in place

**Files:**
- Create: `lib/features/home/presentation/widgets/home_tab_body.dart`, `test/home_tabs_test.dart`
- Modify: `home_screen.dart`, `home_category_items.dart`, `home_hero.dart`

**Interfaces:**
- Consumes: the animated `HomeFolderTabsPanel`, `HomeHeroDelegate`
- Produces: `enum HomeTab { nearbyDeals, globalSearch, buySell, favourites, emergency }`; `homeFolderTabs(BuildContext context, ValueChanged<HomeTab> onSelect)`; `HomeTabBody({required HomeTab tab, ...})`

- [ ] **Step 1: Failing tests:** tapping `Favourites` keeps `HomeScreen` mounted with no route pushed and shows the saved shops list (or its empty state); tapping `Buy / Sell` shows `Buy / Sell is coming soon` in the page and no `SnackBar`; returning to `Nearby Deals` shows the feed with no skeleton.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3: Implement.** `HomeScreen` holds the selected `HomeTab`. The body keeps visited tabs alive and cross-fades in 150ms. Favourites reuses the list content of `WishlistScreen` (`profile_screens.dart`), extracted into a widget that both use. The hero shows the carousel for Nearby Deals only; other tabs collapse `contentHeight` to 0 on plain navy.
- [ ] **Step 4:** Task checks. Ask the user before installing a profile build on the Xiaomi, then run `flutter run --profile` there and confirm no dropped frames while switching. Commit `feat(customer-app): smooth in-place home tabs`.

### Task 6: Home product cards and section headers

**Files:**
- Modify: `home_trending_card.dart`, `home_feed_sections.dart`, `home_section_header.dart`, `home_promo_cards.dart`, `home_brands_section.dart`
- Create: `test/home_trending_card_test.dart`

**Interfaces — produces:** `HomeTrendingCard.width(r) = r.rw(136)`; `height(BuildContext context)` replaces `height(AppResponsive r)` and accounts for text scale.

- [ ] **Step 1: Failing tests** with a discounted item (`₹12` → `₹10`, 17%): the image is square; `Key('home-trending-add')` overlaps the image's lower right; `17% OFF` is shown below the price; no exception at `TextScaler.linear(1.3)`; after `onAdd`, the stepper shows the quantity in the same place.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3: Card layout:** square image (radius 12) on `AppColors.tile`; compact `ADD` button or stepper (height `r.rw(30)`) overlapping the lower right by half; then `price` + struck MRP (`caption`), discount (`caption`, `brandOrange`), name (`body` 13, max 2 lines), rating when present. No outer card border; no `Spacer` gap for short names.
- [ ] **Step 4:** Section headers use `AppText.headline`, the action uses `label` in orange. Promo and brand cards use `AppText` styles. Replace remaining `GoogleFonts` calls in these files.
- [ ] **Step 5:** Task checks. Commit `feat(customer-app): denser home product cards`.

### Task 7: Explore

**Files:**
- Modify: `lib/features/search/presentation/widgets/{explore_feed_widgets,explore_grid,explore_header,search_input_bar}.dart`, `search_screen.dart`, `test/explore_grid_test.dart`

**Interfaces — produces:** the Explore search bar takes `List<String> hints`; `search_screen.dart` passes them per chip.

- [ ] **Step 1: Update tests first.** `find.text('Shop Now')` → `findsNothing`; tapping the shop card still reports the tile; `Search Jobs` → `findsNothing` while the All tab is selected. The model-level `ctaText` test stays. Add cases with zero and with one shop tile: no exception, no rail or `New nearby` header, and the empty state shows for zero.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3: Shop card:** remove the `ClipOval` avatar and `_NavyPillButton` (delete the class if unused); add a chevron at the row's right. Name uses `title`, meta `caption`.
- [ ] **Step 4: Hints:** All → `Search shops, products, services`; Shops → `Search shops`; Products → `Search products`; Food → `Search food and restaurants`; Services → `Search services`.
- [ ] **Step 5:** Section titles use `headline`; rails, pills and product cards use `AppText`. Top tab art renders at one size, with the grid icon for "All" matched to it.
- [ ] **Step 6:** Task checks, plus a run with one shop and with none. Commit `feat(customer-app): refine Explore`.

### Task 8: Categories

**Files:**
- Modify: `lib/features/categories/presentation/widgets/categories_widgets.dart`, `categories_screen.dart`, `test/categories_screen_test.dart`

**Interfaces — produces:** `CategoriesTileRow({required items, required onTap})`; the unused `rows` parameter and the carousel size helpers are removed, and the skeleton is updated to match.

- [ ] **Step 1: Failing test:** at 390 wide, eight tiles lay out four per row (the fourth and fifth tiles have different `dy`; the first four share one).
- [ ] **Step 2:** Run → FAIL (three per row).
- [ ] **Step 3:** Four columns, gap 8, side padding 16. Tile: square `AppColors.tile` (radius 12), no shadow; label below it, outside the tile, `caption` in navy, centred, max 2 lines. Section titles use `headline`.
- [ ] **Step 4:** Spotlight and lifestyle cards use `AppText`. Task checks. Commit `feat(customer-app): four-across category grid`.

### Task 9: Orders tab and cart entry

**Files:**
- Modify: `home_bottom_nav.dart`, `lib/features/shell/presentation/customer_shell.dart`, `lib/core/routing/{app_router,app_back}.dart`, `lib/features/cart/presentation/{cart_screen,cart_navigation}.dart`, `lib/features/cart/presentation/widgets/cart_widgets.dart` (`CartHeader`), `lib/features/orders/presentation/orders_screen.dart`, `orders_shared_widgets.dart` (`OrdersHeader`), `lib/features/profile/presentation/profile_screen.dart`, `test/navigation_stack_test.dart`

**Interfaces — produces:**
- `enum HomeNavItem { home, search, categories, orders, profile }` (same positions)
- Branch 3 serves `AppRoutes.orders` (path string unchanged, so deep links keep working); `AppRoutes.cart` and its checkout children become root-navigator routes wrapped in `wrap(...)`
- `goToCart(context)` pushes `AppRoutes.cart`
- `OrdersHeader({required onHelp, VoidCallback? onBack})`, `CartHeader({required itemCount, VoidCallback? onBack})`

- [ ] **Step 1: Failing tests:**
  - `decideAppBack(canPop: false, path: AppRoutes.orders)` → `goHome`; `isTabRootPath(AppRoutes.cart)` → false.
  - With one item in the cart, the shell shows `Key('view-cart-bar')` on Home, Explore, Categories and Orders, and tapping it opens `CartScreen` with a back button.
  - The bottom bar shows `Orders` and no `Cart`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3: Nav bar:** label `Orders`; iOS symbol `bag`; other platforms `LucideIcons.package` / `Icons.receipt_long_rounded`. Remove `cartBadgeCount`.
- [ ] **Step 4: Routing** as in Interfaces. Replace `context.push(AppRoutes.orders)` in the profile with `context.go`. Check other `go(AppRoutes.cart)` callers with `grep -rn "AppRoutes.cart\|goToCart" lib`.
- [ ] **Step 5: Shell:** show the View Cart bar on the Home, Explore, Categories and Orders roots whenever the cart has items, with no scroll gating. On Home it stacks with the active order peek.
- [ ] **Step 6: Orders screen as a tab:** no back button at the tab root; bottom padding clears the bar; call `setOrdersScreenVisible` from a listener on `customerMainTabIndexProvider` instead of `initState`/`dispose`. Cart screen drops `MainTabScope`.
- [ ] **Step 7:** Task checks, including the order-status push route (`router.go(AppRoutes.orders)`) and back from checkout. Commit `feat(customer-app): Orders tab, cart from the View Cart bar`.

### Task 10: Cart and Orders visuals

**Files:**
- Modify: `cart_screen.dart`, `cart_widgets.dart`, `orders_screen.dart`, `past_orders_widgets.dart`, `active_orders_widgets.dart`, `orders_shared_widgets.dart`, `test/cart_screen_test.dart`

**Interfaces — produces:** `CartSellerSection` gains `bool showCheckoutButton = true`.

- [ ] **Step 1: Failing tests:** with one shop group the checkout button is outside the `ListView` (pinned); with two groups there are two checkout buttons inside it.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3: Cart:** shop row with a 40px image; line thumbnails 56px and a 32px stepper; bill summary in its own bordered card; with exactly one group the Checkout button is pinned at the bottom above the safe area.
- [ ] **Step 4: Orders:** cards with 12px padding, thin border, no shadow; shop name `title`, status and items `caption`, total `price`. Keep the existing reorder, track, rate and help actions.
- [ ] **Step 5:** Task checks with empty and filled states (do not place an order). Commit `feat(customer-app): tidier cart and order cards`.

### Task 11: Profile

**Files:**
- Modify: `profile_screen.dart`, `lib/features/profile/presentation/widgets/profile_widgets.dart`
- Create: `test/profile_screen_layout_test.dart`

**Interfaces — produces:** `ProfileIdentityCard({required String name, required String phone, required String email, required String? avatarUrl, required bool isPremium, required VoidCallback onEdit, required VoidCallback onPremium})`, replacing `ProfileHeroCard` and `ProfilePremiumBanner` (delete both, and `_PremiumGlow`).

- [ ] **Step 1: Failing tests:** one identity card with `Edit profile`; the strip reads `Join Gloxal Premium` (or `Premium member`) and tapping it calls `onPremium`; `My Orders`, `My Bookings`, `Saved shops` and `Wallet` rows are gone; `Saved Addresses`, the product `Wishlist`, `Help Center` and `Log Out` remain.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3: Identity card:** white top with avatar, name (`display`), phone (`caption`) and "Edit profile" in orange; joined below, a navy strip with a crown, one line of text and a chevron.
- [ ] **Step 4: Page:** background `AppColors.pageTint`; stat tiles unchanged in behaviour (Orders, Bookings, Wallet off iOS, Saved); groups are white cards with the heading inside and an orange 3px marker at its left; rows are one line with a thin icon, the value (for example the address count) on the right, and a chevron. Notification switches stay.
- [ ] **Step 5:** Task checks, including 1.3x text. Commit `feat(customer-app): combined profile and Premium card`.
