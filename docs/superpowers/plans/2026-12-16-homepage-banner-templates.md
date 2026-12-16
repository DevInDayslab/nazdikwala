# Homepage Banner Templates Implementation Plan

**Goal:** Vendor-designed homepage banners with vendor and admin preview.
**Spec:** `docs/superpowers/specs/2026-12-16-homepage-banner-templates-design.md`
**Execution:** inline, no commits until asked, no migration run against production.

## Contract
`design`: `{mode: TEMPLATE|POSTER, templateId?: spotlight|showcase|offer|arch|coupon|word,
color: #RRGGBB, line1?, line2?, offer?, kicker?, subline?, word?, cta?}`.
`imageUrl` is the finished 1170x480 picture. Home placements return designed ads only
with `designed=1`.

## Tasks
- [ ] Backend: `0055_ad_design.sql`, schema, `adBannerDesignSchema`, create/update,
      back to PENDING on picture/headline change, serializers, admin list, one pure test.
- [ ] Vendor app: `growth/presentation/banner/` (model, canvas, designer, app mock),
      create screen, preview on campaign detail, PNG export and upload.
- [ ] Customer app: parse `design`, flat-colour slide with Sponsored chip, 3 ads + Gloxal
      slides up to 4.
- [ ] Admin panel: banner inside app mock, full size before approve/reject.
- [ ] Analyze, affected tests, hand check in simulator.

## Review Focus
- Long text at the limit must not overflow the canvas.
- Old banners without `design` render as before.
- Large system text size must not change the exported picture.
- Submitting before fonts or photo have loaded must not export a blank.
- Old customer apps must not receive designed banners.
