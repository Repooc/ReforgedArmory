[![Discord](https://img.shields.io/discord/1162274244487561216?style=for-the-badge&logo=discord&label=Discord)](https://repoocreforged.dev/discord) [![GitHub](https://img.shields.io/github/stars/repooc/ReforgedArmory?style=for-the-badge&logo=github)](https://github.com/Repooc/ReforgedArmory)

# ReforgedArmory

Equipment details for character and inspect windows: item levels, enchants, gems,
missing enhancements, slot backgrounds, and character durability. ReforgedArmory
runs independently. With ElvUI enabled, the same settings also appear under
**ElvUI > Repooc Reforged > ReforgedArmory**.

Install the `ReforgedArmory` folder into your client's `Interface/AddOns` directory.
Use `/ra` or `/reforgedarmory` to open settings, or select ReforgedArmory in Blizzard
addon settings. ElvUI is optional; required Ace3 libraries are bundled. Profiles
belong to ReforgedArmory and can be managed through its Profiles tab.

The **Sharing** tab exports the current profile and previews imports before
creating and activating a new named profile. Existing profiles are preserved.
Exports currently include all recognized settings, including effective defaults;
default-valued settings are not stripped before compression. Import validation
uses the defaults for structure/types, plus fixed checks for rendering-sensitive
values, and does not depend on the current profile's options or slider ranges.
Exports include Character, Inspect, warnings, datatext settings, and enchant
replacement usage. Global replacement definitions are optional; imports keep
existing conflicting text unless you explicitly enable overwriting. Changes to
global definitions can affect all profiles using them. Replacement text stays
global, while each profile can enable or disable individual EnchantID replacements
and abbreviations. Existing profiles keep all replacements enabled by default.

Sharing strings start with `!ReforgedArmory:1!`, followed by standard Base64 of
zlib-compressed CBOR. The codec uses native `C_EncodingUtil` APIs on supported
clients; no serialization or compression libraries are required. CBOR string
values and map keys use byte strings, while enchant and slot IDs remain numeric.
The payload includes format version, addon version, game flavor, profile name,
profile settings, and optional replacement definitions.

The shared code targets Retail, Classic Era/Hardcore/Season of Discovery,
Anniversary/Burning Crusade Anniversary, Mists Classic, and Wrath Titan. Client
metadata follows local Blizzard source branches. Controls and equipment slots
follow available APIs. Source checks and mocked tests do not replace in-game
verification; Wrath Titan has not been tested in game.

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

The rework starts with its own defaults and profiles. Legacy ElvUI armory settings
and enchant replacements are not imported.
Disable older armory addons while testing. When Armory overlays are
enabled, overlapping ElvUI item-information options are disabled with a chat notice.
Disabling an Armory overlay restores the ElvUI option it changed. Disabling the
addon also cancels scans and restores native level-text/model-control settings.

Warning settings have independent missing-enchant and empty-socket checks, plus
per-slot exclusions. Character and Inspect keep separate choices. Inspect options
include **Copy Character Settings** for shared appearance and warning settings;
Inspect anchors stay valid and Character-only settings are omitted.

Each window has an **Equipment Summary** group with its own Enable toggle,
font, and position settings. These panels default to disabled. Character shows
missing-enchant, empty-socket, and low-durability counts; Inspect shows enhancement
counts without guessing another player's durability. Hover for affected slots,
manually excluded slots, and eligibility/loading details. Unknown or loading
items remain separate from confirmed issues. Summaries reuse each window's
current scan and clear when that window closes or its overlay is disabled.
Warning-indicator tooltips identify the slot and include empty-socket counts.

**Display** selects **Panel** or **Item Level Mouseover**. Mouseover attaches the
summary tooltip to RA's average item level and requires that display to be enabled.
Panel placement supports Top/Bottom, Left/Center/Right alignment, and X/Y offsets.
Bottom also offers **After Last Tab**, following the rightmost visible bottom tab
and falling back to bottom right when none are visible. Zero offsets add no gap.
Panel borders follow the active Character/Inspect skin, including ElvUI's Thin
Borders setting; unskinned windows use Blizzard tooltip styling.

**Layout Preview (Start/Stop)** displays labeled sample item levels, long enchant
text, gems, sockets, and warnings in an open Character/Inspect window. Display
settings and slot exclusions still apply. Preview is session-only and ends when
the window closes, its overlay is disabled, or the UI reloads. Real audit summaries
are hidden during preview; sample data never enters the datatext or saved profiles.

The **ReforgedArmory** LibDataBroker data source shows player item level,
enhancement/durability issues, and lowest durability. Hover for counts and affected
slots; uncertain eligibility and loading items are reported separately. Left-click
opens Character; right-click opens RA's datatext options. It uses the LDB library
provided by a display addon and registers automatically if that display loads later.
No display addon is required for the character/inspect overlays.

Select **LDB: ReforgedArmory** on an ElvUI datatext panel. Content settings live in
both **ReforgedArmory > Datatext** and **ElvUI > DataTexts > Customization >
LDB: ReforgedArmory**, using the same RA profile data. ElvUI retains its own label,
icon, text, and panel-style controls. Other LDB displays use RA's options.
Summary refreshes are event-driven and reuse cached equipment data; no idle polling.

Localization lives in `ReforgedArmory/Locales`, with English loaded first and
12 locale files. Every file contains the same complete key set in case-insensitive
alphabetical order by English key. Translators only need to edit the quoted values;
keep keys, format placeholders, color codes, and line breaks intact. Untranslated
values remain in English, and each file includes translator notes.
Established short UI labels have partial translations using
matching ElvUI locale wording; flavor-specific terminology and uncertain text keep
English fallbacks. Most descriptions still need translations. Replace values
without changing keys. Translations load directly from RA's files, so ElvUI is
not required for localization.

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

[CurseForge](https://www.curseforge.com/wow/addons/reforgedarmory-elvui-plugin) |
[Wago](https://addons.wago.io/addons/e56nlmG9) |
[Support](https://discord.com/channels/1162274244487561216/1244708563734237207)
