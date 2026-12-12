# ReforgedArmory development scope

This records the current scope and separates implemented work from proposals.
It is not a release promise or a list of features to add automatically.

## Established direction

- Standalone addon, with optional ElvUI configuration and styling integration.
- Target all official WoW flavors; detect available client APIs and native panels.
- Keep Character and Inspect preferences independent, with shared settings copy.
- Preserve Blizzard's stat calculations and native tooltips. Avoid decisions based
  on restricted stat values or replacing native calculation inputs.
- Keep locale files complete and sorted. Keep local tests out of published code.
- No layout presets unless someone requests them.

## Current implementation

- Equipment overlays, separate warning/background controls, equipment summaries,
  broker display, profile sharing, gem tooltips, and appearance tooltips.
- Session-only layout preview for supported overlays and sample transmog markers.
- Optional Retail stats customization. Pooled panels support visibility, ordering,
  collapse state, fonts, alignment, and spacing. Newer ScrollBox panels support
  fonts while retaining their native layout/provider.
- Optional customization of the native Item Level heading and number where that
  section exists. This remains separate from RA's average-item-level overlay.
- Category-based Classic stats panels support label/value/header fonts while
  retaining native order, collapse persistence, geometry, and tooltips.
- Era/TBC/Wrath fixed-row panels support player label/value and resistance fonts,
  preserving native dropdowns, layouts, and tooltip behavior.
- Titan-style pooled panels and native ScrollBox panels support fonts only;
  Blizzard retains pool/provider ownership, visibility, ordering, and geometry.

## Transmog styling: implemented, awaiting in-game review

The tinted spellbook navigation texture has been replaced. S&L's small mirrored
corner arrow supplied the visual direction; RA retains its own client-compatible
appearance lookup and tooltip handling.

Approved styling pass:

- A small, flat corner marker as the default, replacing the navigation-button art.
- Filled Corner, Corner Bracket, Thin Corner Bracket, and Dot choices with normalized
  dimensions and visible bounds, sharing size and placement preferences.
- Mirrored outer-corner placement for the two equipment columns, plus explicit
  corner selection where preferred.
- Configurable tint, size, and X/Y offsets, independent of warning indicators.
- Edge Bar style with durability-style anchors, length/thickness controls, and
  separate side-slot and weapon settings. Switching styles preserves both layouts.
- Existing appearance tooltip and clearly identified sample markers in preview.
- Optional soft pulsing glow around the item slot, sharing the marker tint.
  Glow defaults off and stops when the appearance marker hides.

Review the result in game before adding more indicator styles or effects.

## Subsequent work

- Collect dev-tester reports for the stats and equipment controls while continuing
  API-guarded compatibility work independently of manual PTR testing.
- Evaluate further Classic layout controls against native structures and tester
  reports. Issue #41's category ordering/collapse behavior already exists in the
  inspected Classic source; preserve those native controls and persistence.
- Verify inspected upgraded item levels on an actual MoP client for issue #74.
- Validate a fresh release package after the final feature set is settled.

Live testing so far is primarily Retail PTR. Local mocked coverage supports
development but does not establish visual or taint correctness in other clients.
