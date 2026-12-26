# Scoopify

[![CI](https://github.com/kejith/Scoopify/actions/workflows/ci.yml/badge.svg)](https://github.com/kejith/Scoopify/actions/workflows/ci.yml)

World of Warcraft addon for WoW Forever (`16001`; it also lists the Classic and Retail interfaces, but has not been run there) that celebrates your critical hits with customizable sounds and tracks both **per-character** and **account-wide** scoop counters.

The addon speaks English and German and follows the language of the game client.

## Features

- **Damage and heal crits:** counted separately in a **current** counter you can reset, a **character total** and an **account total**.
- **Counter window:** tooltip-style window with a title bar on hover (settings, pause, reset, close). Move, resize and lock it, and show or hide every element. It flashes on crits, and its tooltip lists the totals and all your characters.
- **Group filter:** in a group only crits that match your class and your casts count (or those on a target that attacks you, or all).
- **Less noise:** sound cooldown (`/scoop throttle`), playback chance (`/scoop chance`), and mute in raids, in dungeons or outside of combat.
- **Flexible sound engine & launcher integrations:**
  - **Single (Global):** Play one chosen sound for all characters.
  - **Random (Pool):** Randomly picks from your checked sound pool without playing the exact same sound twice in a row.
  - **Per Character:** Assign a different sound to each character.
  - **Heal Crit Sound:** Optionally assign a dedicated sound for critical heals.
  - Ships with the classic `crit.mp3` sound plus 8 built-in WoW SoundKit presets, supports `LibSharedMedia-3.0` if installed (with searchable sound picker dropdown), and lets you register your own `.mp3`/`.ogg` files or numeric SoundKit IDs right from the settings panel.
  - Includes **Addon Compartment**, optional draggable **Minimap button**, and **LibDataBroker (`LDB`)** integration.
- **Crit detection:** Forever keeps the combat log from addons and the amount of a hit secret. There Scoopify counts crits by `UNIT_COMBAT`: damage on your current target, heals on you, your target, your pet and your group. It therefore knows no records and no amounts.
- **With the combat log:** where the client lets addons read it (`COMBAT_LOG_EVENT_UNFILTERED`), the settings also offer crit streaks, the session's crit rate and filters by minimum amount, spell, DoT/HoT ticks, auto-attacks, pets and overheal. This part is only tested in the simulation, not in a Classic client; without the combat log it is hidden.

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
| `/scoop stats` | Print the current, character and account counters in chat |
| `/scoop test` | Preview the active sound and HUD flash without incrementing counters |
| `/scoop mode single\|random\|char` | Switch sound playback mode |
| `/scoop theme [classic\|velvet\|vivid]` | Switch HUD color scheme (`Classic` / `Velvet Rose` / `Vivid Rose`) |
| `/scoop throttle <sec>` / `/scoop chance <1-100>` | Configure sound cooldown throttle (seconds) and playback chance (%) |
| `/scoop addsound <file> [name]` | Register a custom file from `Scoopify\sounds\` or a SoundKit ID |
| `/scoop reset` / `reset current` | Reset the current counter only (keeps character & account totals) |
| `/scoop reset char` | Reset the counters of this character (keeps account total) |
| `/scoop reset all` | Reset all counters across all characters (with confirmation) |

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
