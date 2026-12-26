# Changelog

All notable changes to Scoopify will be documented in this file.

## [Unreleased]

- Do not count a crit on yourself or a friendly target as your own damage crit.
- Play crit sounds without going through every LibSharedMedia sound each time.
- A newly added sound is played at once, and a sound the game cannot play is now reported (the message never showed before).
- Remove the unfinished setting "sound in PvP only", which no menu or command could switch on, and a few unused texts. Your settings and counters are kept.

## [1.7.1] - 2026-12-26

- Remove the crit records with everything that belonged to them: the lines in the window, the tooltip and spell tooltips, the record banner, record sound, screenshots, chat announcements, ignored targets and `/scoop records`. WoW: Forever does not tell addons how hard a crit hit, so they always stayed at 0 there. Counters and settings are kept.
- Hide what needs the combat log on clients that do not give it to addons, such as Forever: streaks, crit rate and the filters by amount, spell, ticks, auto-attacks, pets and overheal.
- Fix the version shown in the settings and the overlapping options in German.

## [1.7.0] - 2026-12-12

- Add configurable sound throttle/cooldown (`/scoop throttle`) and playback chance (`/scoop chance`), DoT/HoT, Auto-Attack, Pet, Minimum Damage/Heal, Overheal, and Trivial target filters, plus GUI & slash Spell Whitelist/Blacklist and Target Blacklist controls.
- Add per-spell critical and normal hit records (`/scoop records`) displayed directly in spell tooltips, optional On-Screen New Record Splash Banner, Crit Streak counter (with optional HUD line and 3x/5x/10x milestone banners), Session Crit %, deferred post-combat announcements, optional Auto-Screenshot on records, and context auto-mute (Raid/Dungeon/PvP/Solo).
- Add Addon Compartment icon, optional draggable minimap button, and LibDataBroker (`LDB`) integration.
- Improve Settings UX with segmented radio buttons, conditional dimming, dynamic scroll height, searchable sound dropdown (for large LibSharedMedia libraries), and clear Random Pool LSM guidance.
- Fix `ResetAll()` Blizzard statistics baseline bug, scrollable sound popup dismissal on outside click, redundant `ApplyColorScheme` work in `UI:Layout()`, and missing localization for slash errors and sound counts.

## [1.6.0] - 2026-12-10

- Add Velvet Rose and Vivid Rose color schemes (`/scoop theme`).
- Add compact hover HUD and smart group crit attribution.

## [1.5.1] - 2026-12-08

- Remove status bars and keep clean DMG/HEAL text layout inside the HUD frame.

## [1.5.0] - 2026-12-08

- Match GoldPerHour tooltip window style and make every HUD element configurable.
