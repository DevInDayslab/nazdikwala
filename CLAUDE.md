# GLOXAL — Flutter UI Engineering Standards

## Design Philosophy
- Premium, minimal, modern Indian marketplace.
- Deep navy as primary colour.
- Orange as a restrained accent.
- White backgrounds and subtle neutral surfaces.
- Consistent typography, spacing and corner radii.
- Avoid generic AI-generated UI patterns.

## UI Implementation
- Always inspect existing components and theme before coding.
- Reuse shared widgets and design tokens.
- Prefer small, reusable Flutter widgets.
- Support different screen sizes and text scaling.
- Respect SafeArea, keyboard insets and scrolling.
- Avoid hardcoded dimensions where responsive constraints are needed.
- Include loading, empty, error and success states.

## Visual Quality
- Check alignment, spacing and visual hierarchy.
- Prevent overflow, clipping and unwanted scrolling.
- Ensure consistent icon sizes and image treatments.
- Maintain accessible contrast and touch targets.
- Use subtle, purposeful animations.

## Testing and Token Use
- Visual, hands-on testing in the simulator is the primary way to verify UI work.
- Do not write new or long automated tests unless the user asks for them. A short
  test is acceptable only for risky business logic (money, cart, orders, auth)
  that cannot be checked by using the app.
- Run only the existing tests that cover the changed code, not the full suite. If
  a change breaks one, fix it with the smallest possible edit.
- Save tokens: keep command output short, and take only the screenshots needed to
  check the change.

## Running the App
- Keep one `flutter run` session per app on the simulator and reuse it. Check for
  a running one before starting another.
- Start it with a pid file, then apply changes by signal:
  `flutter run -d <simulator-id> --pid-file <file>`;
  `kill -USR1 $(cat <file>)` hot reloads, `kill -USR2 $(cat <file>)` hot restarts.
- Hot reload by default. Hot restart when state or initialisation changes
  (`main`, providers, `initState`, static or global values).
- Stop and run again only when required: native code, `pubspec.yaml`
  dependencies, assets, or build configuration changed.

## Mandatory Quality Assurance
After implementing a screen:
1. Run dart format.
2. Run flutter analyze.
3. Launch the screen in a simulator.
4. Use it by hand: tap through the icons, buttons and options that changed and
   confirm each one looks right and does what it should.
5. Capture and inspect screenshots.
6. Identify and fix visual inconsistencies.
7. Repeat until the screen meets the design requirements.

Never declare UI work complete without visual verification.
Preserve existing business logic and functionality.
