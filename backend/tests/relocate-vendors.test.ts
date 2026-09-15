import { describe, expect, it } from "bun:test";

import {
  nextRelocatePosition,
  resolveRelocateBase,
  shouldSkipRelocate,
} from "../src/db/relocate-vendors.js";

describe("relocate vendors", () => {
  it("moves an already-relocated cluster without stacking Bhopal offsets", () => {
    const mountainView = { lat: 37.422, lng: -122.084 };
    const nearby = { lat: 37.425, lng: -122.08 };
    const target = { lat: 28.6139, lng: 77.209 };

    const base = resolveRelocateBase([mountainView, nearby]);
    expect(base.lat).toBeCloseTo(37.4235, 4);
    expect(base.lng).toBeCloseTo(-122.082, 4);

    const movedAnchor = nextRelocatePosition(
      mountainView.lat,
      mountainView.lng,
      target.lat,
      target.lng,
      base.lat,
      base.lng,
    );
    const movedNearby = nextRelocatePosition(
      nearby.lat,
      nearby.lng,
      target.lat,
      target.lng,
      base.lat,
      base.lng,
    );

    expect(Number(movedAnchor.lat)).toBeCloseTo(28.6124, 3);
    expect(Number(movedAnchor.lng)).toBeCloseTo(77.207, 3);
    expect(Number(movedNearby.lat)).toBeCloseTo(28.6154, 3);
    expect(Number(movedNearby.lng)).toBeCloseTo(77.211, 3);
    expect(Math.abs(Number(movedAnchor.lng))).toBeLessThan(180);
  });

  it("snaps an overflowed longitude onto the target", () => {
    const next = nextRelocatePosition(
      108.2324898,
      -1119.567,
      37.422,
      -122.084,
      23.2599,
      77.4126,
    );

    expect(next.lat).toBe((37.422).toFixed(7));
    expect(next.lng).toBe((-122.084).toFixed(7));
  });

  it("skips relocate when the cluster is already at the target", () => {
    const base = resolveRelocateBase([
      { lat: 37.422, lng: -122.084 },
      { lat: 37.423, lng: -122.083 },
    ]);

    expect(shouldSkipRelocate(base, { lat: 37.4225, lng: -122.0835 })).toBe(true);
    expect(shouldSkipRelocate(base, { lat: 28.6139, lng: 77.209 })).toBe(false);
  });
});
