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

## Mandatory Quality Assurance
After implementing a screen:
1. Run dart format.
2. Run flutter analyze.
3. Run relevant Flutter tests.
4. Launch the screen in a simulator.
5. Capture and inspect screenshots.
6. Identify and fix visual inconsistencies.
7. Repeat until the screen meets the design requirements.

Never declare UI work complete without visual verification.
Preserve existing business logic and functionality.
