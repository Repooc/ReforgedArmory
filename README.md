[![Discord](https://img.shields.io/discord/1162274244487561216?style=for-the-badge&logo=discord&label=Discord)](https://repoocreforged.dev/discord) [![GitHub](https://img.shields.io/github/stars/repooc/ReforgedArmory?style=for-the-badge&logo=github)](https://github.com/Repooc/ReforgedArmory)

# ReforgedArmory

[![CurseForge Game Versions](https://img.shields.io/curseforge/game-versions/678586?style=for-the-badge&logo=curseforge)](https://www.curseforge.com/wow/addons/reforgedarmory) [![Version (CF)](https://img.shields.io/curseforge/v/678586?style=for-the-badge&logo=curseforge)](https://www.curseforge.com/wow/addons/reforgedarmory) [![GitHub tag](https://img.shields.io/github/v/tag/Repooc/ReforgedArmory?logo=github&label=Version&style=for-the-badge)](https://github.com/Repooc/ReforgedArmory/tags)

[![Patreon](https://img.shields.io/badge/Patreon-F96854?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/repoocreforged) [![Ko-fi](https://img.shields.io/badge/_-KO--FI-red?style=for-the-badge&logo=ko-fi&logoColor=white)](https://ko-fi.com/repoocreforged)

See item levels, enchants, gems, and equipment issues directly in your Character
and Inspect windows. ReforgedArmory works on its own and integrates with ElvUI
when installed.

## Features

- Item levels, enchant names, and gem icons beside equipped items.
- Gem tooltips: hover gem icons to inspect socketed gems.
- Separate warnings for missing enchants and empty sockets, with per-slot exclusions.
- Character durability bars and text, with mouseover display and adjustable positions.
- Optional equipment summaries, shown as a panel or by hovering RA's average item level.
- Transmog corner markers or edge bars with configurable color, placement, and optional glow;
  choose Filled Corner, Corner Bracket, Thin Corner Bracket, or Dot and hover to see
  the appearance item.
- A LibDataBroker equipment summary for ElvUI datatexts and other broker displays.
- Independent Character/Inspect settings, profiles, and profile export/import.

Missing-enchant checks adapt to your WoW version. Uncertain results and loading
items are shown separately from confirmed issues.

## Getting started

Install the `ReforgedArmory` folder in your WoW client's `Interface/AddOns` directory.
Open settings with `/ra` or `/reforgedarmory`.

With ElvUI enabled, settings open under **ElvUI → Repooc Reforged Plugins →
ReforgedArmory**. Without ElvUI, RA opens its own configuration window; settings
are also accessible from Blizzard's addon settings.

Character and Inspect layouts can be configured separately. **Copy Character
Settings** copies shared appearance and warning settings to Inspect.

Under **Enchants**, hide quality icons, use **Short Enchant Names**, or set a
**Maximum Text Width** to keep labels compact. Hover expands shortened or clipped
labels to their full name; **Full Name on Hover** can use a tooltip instead.
A width of `0` leaves labels unrestricted.

Under **Warning Indicator** and **Transmog Indicator**, choose an **Edge Bar** or
**Texture**. Bars offer edge anchors, length, thickness, and separate weapon
settings. Textures offer corner placement, size, and X/Y offsets. Warning textures
include Blizzard alert and exclamation icons alongside the corner shapes and dot.

Under **Character → Durability**, choose **Edge Bar** or **Text Only**. Text Only
places durability in a corner or the center of each equipment slot, with X/Y
offsets. Side slots and weapons have separate placement settings. **Mouseover**
works with either style; font, color, and display format stay configurable.

**Reset Section** restores only the current window's Enchants, Gems, or Equipment
Summary settings. Other sections and profiles are kept.

Under **Character → Stats**, enable optional stat-panel customization. Choose
separate label, value, and header fonts. Supported layouts also offer stat and
category visibility, ordering, collapsed categories, and spacing. Controls follow
the panel available on your client. **Reset Section** restores the native view.
Classic category panels use Blizzard's own ordering and collapse controls; RA
customizes their fonts.
On supported layouts, adjust label/value alignment, value-column width, column
spacing, and header padding. Click category headers to collapse or expand them;
disable **Clickable Headers** to use only the configuration toggles.
Where Blizzard provides the section, **Stats → Item Level** controls its heading
and number separately: visibility, font, size, and alignment. Enable this group
to customize it. RA's **Average Item Level** overlay keeps its own settings.

Under **Equipment Summary**, choose **Panel** or **Item Level Mouseover**.
Summaries default to disabled. Panels support top/bottom placement, alignment,
and X/Y offsets. Mouseover mode requires RA's **Average Item Level** display.

Use **Layout Preview (Start/Stop)** with Character or Inspect open to try sample
gear details while adjusting the layout. Preview follows your display settings,
including durability mouseover, and ends when the window closes or the UI reloads.
Sample transmog markers also appear on clients that support transmog.

For an ElvUI datatext panel, select **LDB: ReforgedArmory**. Content settings appear
under both RA's **Datatext** options and **ElvUI → DataTexts → Customization →
LDB: ReforgedArmory**. Other broker displays use RA's Datatext options.

## Profiles and sharing

Profiles are managed separately from ElvUI. Exports include the full profile;
imports can be previewed before creating and activating a new named profile.
Existing profiles are preserved.

Custom enchant replacements and abbreviations can be included in an export.
Their text is shared across your RA profiles, while each profile chooses which
replacements to use. Review overwrite choices when importing: text changes can
affect other profiles using the same replacement.

## Updating from an older version

When upgrading from an older ElvUI-dependent version, configure RA's layout again.
Legacy ElvUI armory settings and enchant replacements are not automatically imported.

Disable other armory addons that add the same equipment overlays. With ElvUI,
RA temporarily disables overlapping ElvUI item-information displays and restores
the settings it changed when the corresponding RA overlay is disabled.

## Support and translations

Report bugs on [GitHub](https://github.com/Repooc/ReforgedArmory/issues) or visit
[Discord](https://repoocreforged.dev/discord). Include your WoW client/version,
RA version, whether ElvUI is enabled, and any error message or relevant screenshot.

Translations are welcome; see the
[translation guide](https://github.com/Repooc/ReforgedArmory/blob/main/.github/DEVELOPMENT.md#translations).

[CurseForge](https://www.curseforge.com/wow/addons/reforgedarmory) |
[Wago](https://addons.wago.io/addons/reforgedarmory)
