[![Discord](https://img.shields.io/discord/1162274244487561216?style=for-the-badge&logo=discord&label=Discord)](https://repoocreforged.dev/discord) [![GitHub](https://img.shields.io/github/stars/repooc/ReforgedArmory?style=for-the-badge&logo=github)](https://github.com/Repooc/ReforgedArmory)

# ReforgedArmory

See item levels, enchants, gems, and equipment issues directly in your Character
and Inspect windows. ReforgedArmory works on its own and integrates with ElvUI
when installed. ElvUI is optional.

## Features

- Item levels, enchant names, and gem icons beside equipped items.
- Gem tooltips: hover an icon to see the socketed gem when its details are available.
- Separate warnings for missing enchants and empty sockets, with per-slot exclusions.
- Character durability bars and text, with mouseover display and adjustable positions.
- Optional equipment summaries, shown as a panel or by hovering RA's average item level.
- Transmog indicators with appearance-item tooltips on clients that provide the required APIs.
- A LibDataBroker equipment summary for ElvUI datatexts and other broker displays.
- Independent Character/Inspect settings, profiles, and profile export/import.

Warnings follow the equipment rules available for your client. Unknown eligibility
and loading items are reported separately from confirmed issues. Inspect does not
expose another player's durability or profession rank, so RA does not guess them.

## Getting started

Install the `ReforgedArmory` folder in your WoW client's `Interface/AddOns` directory.
Open settings with `/ra` or `/reforgedarmory`.

With ElvUI enabled, settings open under **ElvUI → Repooc Reforged Plugins →
ReforgedArmory**. Without ElvUI, RA opens its own configuration window; settings
are also accessible from Blizzard's addon settings.

Character and Inspect layouts can be configured separately. **Copy Character
Settings** copies shared appearance and warning settings to Inspect.

Under **Equipment Summary**, choose **Panel** or **Item Level Mouseover**.
Summaries default to disabled. Panels support top/bottom placement, alignment,
and X/Y offsets. Mouseover mode requires RA's **Average Item Level** display.

Use **Layout Preview (Start/Stop)** with Character or Inspect open to try sample
gear details while adjusting the layout. Preview follows your display settings,
including durability mouseover, and ends when the window closes or the UI reloads.

For an ElvUI datatext panel, select **LDB: ReforgedArmory**. Content settings appear
under both RA's **Datatext** options and **ElvUI → DataTexts → Customization →
LDB: ReforgedArmory**. Other broker displays use RA's Datatext options.

## Profiles and sharing

RA owns its profiles independently of ElvUI. Exports include the full profile;
imports can be previewed before creating and activating a new named profile.
Existing profiles are preserved. Sharing requires the native encoding APIs
provided by supported, updated clients.

Custom enchant replacements and abbreviations can be included in an export.
Their text definitions are global, while each profile chooses which definitions
to use. Review overwrite choices when importing: changing global text can affect
other profiles using the same definition.

## Client compatibility

The addon targets Retail, Classic Era/Hardcore/Season of Discovery,
Anniversary/Burning Crusade Anniversary, Mists Classic, and Wrath Titan.
Features follow the APIs available on each client; appearance indicators are
hidden where the required data is unavailable.

Hands-on testing of the rework has focused on Retail PTR. Other clients still
need in-game verification, and Wrath Titan has not been tested in game.

## Updating from an older version

The standalone rework starts with its own defaults and profiles. Legacy ElvUI
armory settings and enchant replacements are not automatically imported, so
layouts from older ElvUI-dependent versions need to be configured again.

Disable other armory addons that add the same equipment overlays. With ElvUI,
RA temporarily disables overlapping ElvUI item-information displays and restores
the settings it changed when the corresponding RA overlay is disabled.

## Support and translations

Report bugs on [GitHub](https://github.com/Repooc/ReforgedArmory/issues) or visit
[Discord](https://repoocreforged.dev/discord). Include your WoW client/version,
RA version, whether ElvUI is enabled, and any error message or relevant screenshot.

Translations are welcome. Every locale file includes the same sorted keys;
translate the values while preserving placeholders and formatting.
[Development notes](https://github.com/Repooc/ReforgedArmory/blob/main/.github/DEVELOPMENT.md)
cover local checks, packaging, and contributor details.

[CurseForge](https://www.curseforge.com/wow/addons/reforgedarmory-elvui-plugin) |
[Wago](https://addons.wago.io/addons/e56nlmG9)
