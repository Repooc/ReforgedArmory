# ReforgedArmory development notes

User-facing installation and feature information lives in [README.md](../README.md).

## Profile encoding and validation

Sharing strings start with `!ReforgedArmory:1!`, followed by standard Base64 of
zlib-compressed CBOR. The codec uses native `C_EncodingUtil` APIs on supported
clients; no serialization or compression libraries are required. CBOR string
values and map keys use byte strings, while enchant and slot IDs remain numeric.
The payload includes format version, addon version, game flavor, profile name,
profile settings, and optional replacement definitions.

Imports validate structure and types against addon defaults, with fixed renderer checks. They do not query the current options tree. Exports retain effective defaults rather than stripping them. The native codec is compressed/encoded data, not encryption.

## Client coverage

The addon targets Retail, Classic Era/Hardcore/Season of Discovery,
Anniversary/Burning Crusade Anniversary, Mists Classic, and Wrath Titan.
Features follow the APIs available on each client; appearance indicators are
hidden where the required data is unavailable.

Hands-on testing of the rework has focused on Retail PTR. Other clients still
need in-game verification, and Wrath Titan has not been tested in game.

## Client rules and known limitations

### Character stats customization

Character stats customization defaults to disabled and currently supports Retail.
The pooled native panel supports fixed user-defined category/stat order,
visibility, saved collapsed categories, fonts, and spacing. The newer ScrollBox
panel supports fonts only; its native provider, virtualized layout, and metadata
remain untouched. Older Classic panels retain their native behavior.

The pooled adapter also supports fixed label/value/header alignment, column width,
column spacing, horizontal/header padding, and addon-owned header buttons for
saved collapse state. Column sizing uses frame geometry, never value text or
numeric stats; available width reserves room for labels. FontString anchors,
widths, alignment, and wrapping restore with the native view. Header buttons leave
native scripts intact and reject clicks during combat or restricted states.

The separate `nativeItemLevel` stats group defaults off and requires the active
pooled pane's ItemLevelCategory.Title and ItemLevelFrame.Value. It changes only
their font, alignment, and text visibility, allowing extra number height for larger
fonts. Blizzard owns the displayed value and tooltip; RA neither reads nor
recalculates the number. Native presentation restores when this group or Stats is
disabled/reset. No equivalent section is fabricated for other client layouts.

Secure post-hooks record native stat identifiers outside Blizzard's frames and
decorate native-selected rows after their normal update. RA does not acquire or
release native stat-pool objects, call stat calculation functions, read displayed
stat values, compare numeric stat results, or replace native tooltip handlers.
Layout/font snapshots restore the native presentation when customization is
disabled. Combat changes defer until PLAYER_REGEN_ENABLED; protected, forbidden,
or restricted frames are skipped. These checks are covered by local mocks; live
PTR testing is still needed for visual fit and taint/error behavior.

Classic/MoP sources already save category order and collapse state through native
CVars, including specialization variants. Issue #41 still needs client-specific
reproduction before replacing or supplementing that behavior.

### Equipment

Missing-enchant warnings follow client slots, item type and applicable item-level
limits, with no max-character-level restriction. Midnight supports helm, shoulders,
chest, legs, feet, rings and weapons; older retail enhancements retain their
item-level limits. Mists supports shoulder inscriptions but removes head enchants.
Classic ring checks require your own Enchanting rank; inspect does not expose
another player's profession rank. Forever has separate neck/offhand rules; ring
warnings remain off until its ring eligibility can be verified. These rules do
not validate every individual recipe or special item. Belt-buckle warnings remain
disabled because socket counts cannot reliably identify a buckle. Enchants use
Blizzard's localized tooltip names when available, with library and numeric ID
fallbacks. Custom replacements take priority.
Blizzard and ElvUI retain their native frame layouts.

New gem hovers keep socket metadata alongside the displayed icons. Unknown or mismatched gem data must not be replaced by a guessed hyperlink. Appearance hovers adapt to table/tuple API returns and require matching INSPECT_READY data before using the inspect appearance cache. Neither feature requests extra inspections.

Appearance indicators depend on the corresponding client APIs; unavailable
appearance data must not be presented as a known cosmetic change. Inspect does not
provide another player's durability or profession rank. Profile sharing requires
the complete native encoding API set checked by `IsProfileSharingAvailable`.

## Translations

Localization lives in `ReforgedArmory/Locales`. English loads first as the fallback;
each of the 12 files contains the same complete key set, sorted alphabetically by
English key (case-insensitive). Translate quoted values only. Preserve keys,
`%s`/`%d` format placeholders, `|c...|r` colors, and `\n`/`|n` line breaks.
Untranslated values remain English strings rather than AceLocale `true` entries.

Shared Help/category labels prefer ElvUI translations when available, with RA's
locale values as fallbacks. Core RA strings do not require ElvUI locale tables.

## Local validation

For PTR verification, test both with ElvUI enabled and disabled: open character and
inspect windows, switch inspected players while items load, equip/unequip gear,
change options and profiles, and reload. Check enchants, gems, durability hover,
and that disabling either overlay clears its display. Titan requires a tester
with access before support can be considered verified.

Local addon checks live in ignored `/tests/`; they are not required by CI.
The native-codec mock runner requires `lupa` (Lua 5.1) and `cbor2`:

```sh
python tests/run_native.py
python tests/test_locales.py
```

Tracked release-tool checks run locally and in CI:

```sh
python .github/scripts/test_changelog.py
python .github/scripts/test_announce_release.py
python .github/scripts/test_update_source_version.py
```

Additional ignored checks: `python tests/test_locale_format.py` verifies sorted keys, formatting markers, and standalone locale loading. `python tests/test_package.py` validates a BigWigs-filtered package tree, builds a ZIP, extracts it into a clean temporary directory, and runs mocked startup/feature checks against that extraction. Set `RA_TEST_RELEASE_ROOT` to test a separate packaging directory. Set `PYTHONPATH=.tmp/test-tools` when using the locally installed test dependencies.

## Packaging and release

Transmog offers `Media/TransmogCorner.tga` (filled triangle) and
`Media/TransmogBracket.tga` (user-supplied corner bracket), plus
`Media/TransmogBracketThin.tga` with approximately half the bracket stroke, and
`Media/TransmogDot.tga` with a centered filled circle at 50% canvas diameter.
All four use a 32x32 RGBA canvas. Corner textures fill the canvas with the same
bottom-left orientation; the smaller dot deliberately leaves transparent padding.
The supplied 16x16 bracket was enlarged with nearest-neighbor sampling to preserve
its pixel shape. Texture selection leaves the marker frame's size and anchors
unchanged. All textures use the same tint and corner texture-coordinate handling.
`Media/TransmogGlow.tga` is an original additive soft square ring driven by
an addon-owned looping alpha animation; it requires no external glow library.
Marker/parent hide, page clearing, missing/stale appearance data, and disabling
the feature stop the animation. Preview includes both equipment columns.

Transmog's optional Edge Bar style shares `Modules/SlotBar.lua` anchoring with
durability. Both use the runtime border inset and clamped length/thickness limits.
Side slots support Inside/Outside anchors; weapons have independent edge choices.
Bar preferences are stored separately from texture size, corner, and offsets.
The appearance tooltip, preview, tint, and optional slot glow apply to both styles.

Branch pushes build development ZIPs. Version tags such as `v2.0.0` publish releases
using BigWigs Packager. Both workflows generate notes in `.release/CHANGELOG.md`
from `feat:`, `fix:`, and `perf:` commit subjects; `(internal)` changes are omitted.
Historical `CHANGELOG.md` remains separate. Published ZIPs replace
`@project-version@`; source checkouts use `X-PreviousVersion` with a `-git` suffix.

Uploads use repository secrets `CF_API_TOKEN` (or `CF_API_KEY`) and
`WAGO_API_TOKEN`; GitHub publication uses `GITHUB_TOKEN`. Optional Discord notices
use `DISCORD_COMMITS_WEBHOOK` for development and `ANNOUNCER_BOT_TOKEN` for release
announcements. `DISCORD_RELEASE_FORMAT` selects `embed` (default) or `v2`.
Announcements follow successful packaging. A failed crosspost can be retried with
`--message-id` without posting another message; `--dry-run` previews without sending.
Stable releases also update the source version on `main`; repository rules must
allow the workflow bot to push that metadata change.

Local validation uses BigWigs Packager with `-d -e -l -z`: no uploads, external checkouts, localization replacement, or packager ZIP creation. The local package check creates and verifies the ZIP. Do not describe these mocked checks as a live game-client test.

Warning and transmog indicators share `ConfigureIndicator` texture placement and
`IndicatorBarControls` option construction. Warning keeps the existing `ICON`
profile value, labeled Texture in the UI, so existing icon selections survive.
Warning bar settings are separate from texture offsets and from transmog settings.
Blizzard AlertNew and GossipFrame AvailableQuestIcon textures keep their native
colors and upright orientation; simple shapes and bars use the configured tint.
Warning visibility and reason tooltips still follow enchant/socket checks and
slot exclusions. Changing presentation never changes eligibility or background tint.

Durability offers BAR (default) and TEXT styles. Existing bar geometry and text
preferences remain in place; textOnly stores independent corner and X/Y offsets
for side slots and each weapon. TEXT clears the status-bar texture, hides the
backdrop, and anchors its holder to the slot. Font/format/color/rotation remain
shared with bar text. Text is always enabled in TEXT mode; the stored bar-text
enable preference is retained for switching back. Mouseover and no-durability
handling use the same update path in both modes, including layout preview.
Durability bar options reuse IndicatorBarControls. Column mirroring is derived
from the slot ID rather than assuming Blizzard supplies IsLeftSide metadata.

## Classic category stats adapter

`Core/StatsClassic.lua` recognizes the native `CharacterStatsPaneCategory1`
structure and the `PaperDollFrame_UpdateStatCategory` update function on non-Retail
clients. It styles only existing NameText, Label, and Value regions. It never
reads stat text/values, creates native rows, writes category CVars, changes
geometry/visibility, or replaces tooltip handlers. Individual category updates
style only that category; whole-panel updates and option changes refresh all.
Combat changes defer through the existing stats recovery path. Disabling the
feature/addon or switching the pane to pet stats restores native fonts.

Reference inspected locally: wow-ui-source branch `classic`, commit
`c1789526a4fdb3465b2a5a3e13a31da7cceafd7f`,
`Interface/AddOns/Blizzard_CharacterFrame/Cata/PaperDollFrame.lua` and
`Cata/CharacterFrame.xml`. The native code already implements category ordering
and collapse persistence. RA exposes font controls only for this adapter, leaving
those controls native. Era/TBC/Wrath fixed-row panels and Camelot/Titan's pooled
structure each use separate adapters rather than inheriting the Retail layout
renderer. Coverage uses native-shaped Classic fixtures, not live clients.

## Fixed-row Classic stats adapter

`Core/StatsFixed.lua` recognizes native Era `CharacterStatFrame*` or TBC/Wrath
`PlayerStatFrameLeft*` regions on PaperDollFrame. It styles labels, StatText values,
and the five player resistance values using explicit native names. Player stat
updates and dropdown changes reapply fonts after Blizzard updates. Pet dropdowns
and pet rows remain untouched. Geometry, values, colors, scripts, and dropdown
CVars remain native; absent-header font controls are hidden for these panels.
Reference: the Vanilla/TBC/Wrath PaperDollFrame.lua/xml files under
`classic:Interface/AddOns/Blizzard_CharacterFrame/` in wow-ui-source.

## Pooled and ScrollBox Classic stats adapters

`Core/StatsPooled.lua` recognizes non-Retail CharacterStatsPane pools with an
EnumerateActive API. It styles existing active Label/Value regions and category
Title regions. It never acquires/releases frames, reads native stat values,
changes layout/visibility, or calls stat calculations. Both the outer update and
its internal implementation are post-hooked when available, allowing native pane
switches to discover the matching pooled/ScrollBox styling path. Layout/category
configuration stays Retail-only; the Classic adapters expose supported font controls.

Reference: wow-ui-source `forever` commit
`733304ddcbc8d5253be566457fd2e95f59985d76`, Camelot PaperDollFrame.lua and
CharacterFrame.xml under Interface/AddOns/Blizzard_UIPanels_Game. That native
implementation manages its own statsFramePool and can switch to a ScrollBox pane.
The existing ScrollBox adapter is now available on non-Retail clients with the
same supported frame API. Tests cover both starting pane types, switching between
panes, recycled rows, combat deferral, and restoration without touching native data.

## Configuration refresh lifecycle

`Engine.NotifyOptionsChanged` notifies RA's standalone AceConfig registry and,
when present, ElvUI's own registry/application. Preview start/stop, section resets,
sharing feedback, stats controls, and profile changes use this shared route.
Stats rebuild their option categories when native panel capabilities change after
load-on-demand initialization or pane switches. Capability signatures prevent
rebuilding on every stat update or unrelated addon load. Profile changes explicitly
rebuild category option ordering from the selected profile before notifying hosts.

## Development commit messages

Branch builds use the addon-owned `.github/scripts/announce_commits.py` sender
with the existing `DISCORD_COMMITS_WEBHOOK` secret. These are ordinary webhook
messages: they are never published or crossposted and need no announcement bot.
Release publishing remains controlled by the separate release workflow.

`DISCORD_COMMITS_FORMAT` is a repository variable: `v2` (default) or `embed`.
Components V2 uses a branded container with addon/branch information, linked
commit titles, authors, short body excerpts, compare/build links, and a community
banner on the final part. Both formats use the same commit groups. All pushed
commit entries are included, including internal commits; long text is shortened
with links to full commits. The sender splits at five commits or the text budget,
whichever comes first, so large pushes do not exceed Discord's message limits.

HTTP failures fail the notification step. Rate-limit responses receive bounded
retries using Discord's retry delay; uncertain sends are not automatically retried.
Successful message IDs appear in logs and the Actions step summary. After a
partial failure, inspect Discord and resume using the original push event and
`--start-part N` from the error. Rerunning the whole job can duplicate earlier parts.
No automatic format fallback resends an uncertain message.

Run `python .github/scripts/test_announce_commits.py` for offline payload and
mocked-delivery tests. To preview payload JSON without secrets or network calls:

```sh
python .github/scripts/announce_commits.py --event push-event.json --addon-name "ReforgedArmory" --dry-run
```

Add `--format embed` to inspect the alternate layout. Tests and dry runs never
send messages. Live webhook rendering still requires an actual branch build.
