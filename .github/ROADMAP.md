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
- Classic stats panels currently retain their native behavior.

## Next design review: transmog indicator

The current tinted spellbook navigation texture has not met the desired visual
style. S&L's small mirrored corner arrow is a useful visual reference; RA should
retain its own client-compatible appearance lookup and tooltip handling.

Proposed styling pass, pending in-game review:

- A small, flat corner marker as the default, replacing the navigation-button art.
- Mirrored outer-corner placement for the two equipment columns, plus explicit
  corner selection where preferred.
- Configurable tint, size, and X/Y offsets, independent of warning indicators.
- Existing appearance tooltip and clearly identified sample markers in preview.
- No animated glow in the initial pass. S&L's optional glow can be considered
  separately after the basic marker looks right.

This proposal is not implemented yet. Review the visual direction before adding
more indicator styles or effects.

## Subsequent work

- Finish in-game review of the current stats and equipment controls before
  broadening customization further.
- Add Classic stats adapters against each native panel's structure. Investigate
  issue #41 against the native category-order/collapse persistence already present
  in some Classic sources rather than replacing that behavior by assumption.
- Verify inspected upgraded item levels on an actual MoP client for issue #74.
- Validate a fresh release package after the final feature set is settled.

Live testing so far is primarily Retail PTR. Local mocked coverage supports
development but does not establish visual or taint correctness in other clients.
