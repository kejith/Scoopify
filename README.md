# Scoopify

[![CI](https://github.com/kejith/Scoopify/actions/workflows/ci.yml/badge.svg)](https://github.com/kejith/Scoopify/actions/workflows/ci.yml)

World of Warcraft addon (WoW Forever `16001`, Classic, and Retail) that celebrates your critical hits with customizable sounds and tracks both **per-character** and **account-wide** scoop counters.

The addon speaks English and German and follows the language of the game client.

## Features

- **Damage & Heal crit split, per-spell records & streaks:** Tracks **Damage** and **Heal** critical hits separately across your resettable **Current** counter, **Character Total**, **Account Total**, **per-spell crit & normal records** (also shown directly in spell tooltips!), **crit streaks** (with optional HUD display and 3×/5×/10× milestone banners), and **session Crit %**.
- **GoldPerHour-style WoW HUD & Record Splash Banner:** Classic tooltip-border window with slim title bar (`Settings`, `Pause/Play`, `Reset Current`, `Close`), clean **DMG** & **HEAL** text counters, optional Crit Streak display, golden footer divider, horizontal resizing, and individual checkboxes in Settings to show or hide every single element (*Current Counter*, *Damage*, *Heal*, *Crit Records*, *Crit Streak*, *Character Total*, *Account Total*). Flashes on crits (gold on new records, emerald green on heals), displays an optional on-screen **New Record Splash Banner**, supports optional **Auto-Screenshot** and **post-combat chat announcements**, and shows a class-colored character leaderboard on hover.
- **Smart filters, throttling & context auto-mute:**
  - Configurable **sound throttle / cooldown** and **playback chance (1–100%)** to prevent AoE audio spam.
  - Independent filters for **DoT/HoT ticks**, **Auto-Attacks**, **Pet crits**, **Minimum Damage/Heal threshold**, **Overheal ignore**, **Trivial/grey targets**, **Spell Whitelist/Blacklist**, and **Target Blacklist** (editable in Settings or via slash commands).
  - **Context auto-mute** toggles for Raids, Dungeons, PvP, and Solo play.
- **Flexible sound engine & launcher integrations:**
  - **Single (Global):** Play one chosen sound for all characters.
  - **Random (Pool):** Randomly picks from your checked sound pool without playing the exact same sound twice in a row.
  - **Per Character:** Assign a different sound to each character.
  - **Heal Crit Sound & New Record Sound:** Optionally assign dedicated sounds for critical heals and new crit records.
  - Ships with the classic `crit.mp3` sound plus 8 built-in WoW SoundKit presets, supports `LibSharedMedia-3.0` if installed (with searchable sound picker dropdown), and lets you register your own `.mp3`/`.ogg` files or numeric SoundKit IDs right from the settings panel.
  - Includes **Addon Compartment**, optional draggable **Minimap button**, and **LibDataBroker (`LDB`)** integration.
- **Restriction-safe crit detection:** Uses `COMBAT_LOG_EVENT_UNFILTERED` when unrestricted and automatically falls back to `UNIT_COMBAT` (with `issecretvalue` guards and a configurable group filter) on clients where combat log reading is restricted.

## Installation

Install **Scoopify** via [CurseForge](https://www.curseforge.com/wow/addons/scoopify-crit-sound) or unpack the zip of the [latest GitHub release](https://github.com/kejith/Scoopify/releases/latest) into `World of Warcraft\_forever_\Interface\AddOns` (or the `Interface\AddOns` folder of your WoW flavor) so that the folder `Scoopify` sits directly inside `AddOns`. Fully restart the game client so WoW detects the audio files.

## Adding custom sounds

1. Place `.mp3` or `.ogg` files into `Interface\AddOns\Scoopify\sounds\`.
2. Fully restart the WoW client (`/reload` does not discover newly added files on disk).
3. Register the file in-game via `/scoop menu` (under **Custom Sound Files**) or with `/scoop addsound bonk.mp3 Bonk`.

You can also enter a numeric WoW `SoundKit` ID (for example `8959`) instead of a filename.

## Commands

Both `/scoopify` and `/scoop` work:

| Command | Effect |
| --- | --- |
| `/scoop` | Show command help |
| `/scoop on` / `off` | Enable or disable the addon |
| `/scoop menu` | Open the settings panel |
| `/scoop ui` | Show or hide the counter window |
| `/scoop lock` | Lock or unlock the counter window |
| `/scoop stats` | Print character, streak, Crit %, and account-wide statistics in chat |
| `/scoop records` | Print your top per-spell critical and normal records in chat |
| `/scoop test` | Preview the active sound and HUD flash without incrementing counters |
| `/scoop mode single\|random\|char` | Switch sound playback mode |
| `/scoop theme [classic\|velvet\|vivid]` | Switch HUD color scheme (`Classic` / `Velvet Rose` / `Vivid Rose`) |
| `/scoop throttle <sec>` / `/scoop chance <1-100>` | Configure sound cooldown throttle (seconds) and playback chance (%) |
| `/scoop addsound <file> [name]` | Register a custom file from `Scoopify\sounds\` or a SoundKit ID |
| `/scoop reset` / `reset current` | Reset the current counter only (keeps character & account totals) |
| `/scoop reset char` | Reset current character counter and record (keeps account total) |
| `/scoop reset all` | Reset all counters and records across all characters (with confirmation) |

## Development

`tests/test_addon.py` runs the addon in Lua 5.4 against a stubbed WoW API:

```bash
just check-fast   # or: uv run tests/test_addon.py
```

Texts live in `Locales.lua`. English is the default; additional locales override only the strings they translate.

## Releases

Releases are automatic. Bump `## Version:` in `Scoopify.toc`, add a matching `## [<version>] - YYYY-MM-DD` section to `CHANGELOG.md`, and push to `main`:

1. CI runs `tests/test_addon.py` and packages a test zip verified by `tests/check_package.py`.
2. When the version has no tag yet, CI creates `v<version>` and triggers `release.yml`, which extracts that version's section from `CHANGELOG.md` (or uses the optional `workflow_dispatch` `changelog` input, falling back to git commits if omitted) and publishes with Markdown release notes to GitHub Releases and CurseForge (when `CF_API_TOKEN` is configured).

### The CurseForge page

CurseForge has no interface for the description and the pictures of a project, so they are updated by hand from this repository. `just store` paints the pictures in `docs/store` with the addon's own interface code (it needs a local export of the game's art), `docs/curseforge-description.md` is the text, and `just store-status` lists what changed since the last release. The routine for a release is in [docs/curseforge.md](docs/curseforge.md).

## Credits

Inspired by the original **Scoops** addon by **VVoidWalkerr**, using the classic Scoops sound (`sounds/crit.mp3`) from [vassilly](https://www.twitch.tv/vassilly).

## License

GPL-3.0 — see [LICENSE](LICENSE).
