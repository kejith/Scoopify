![Scoopify](https://raw.githubusercontent.com/kejith/Scoopify/main/docs/store/banner.jpg)

**Scoopify plays a sound for your critical hits and heals and counts them**, per character and for the whole account. Made for WoW: Forever. It also lists the Classic and Retail interfaces, but has not been run there.

![The counter, its statistics and the messages in the chat](https://raw.githubusercontent.com/kejith/Scoopify/main/docs/store/1-counter.jpg)

## The counter

- Damage and heal crits, counted separately: a counter you can reset, the total of the character and that of the account
- The totals and all your characters in the tooltip; lines for the totals can also be shown in the window
- Move it, resize it, lock it; every line can be switched on or off
- Title bar with pause, reset and settings, shown on hover
- Minimap button (off by default), addon compartment and LibDataBroker

## Sounds

- One sound for all characters, a random one from your pool, or one per character
- An optional sound of its own for heals
- The classic Scoops sound and eight of the game are included; sounds from LibSharedMedia-3.0 show up in the list
- Your own files: put an `.mp3` or `.ogg` into `Interface\AddOns\Scoopify\sounds`, restart the game (`/reload` is not enough) and add it in the settings or with `/scoop addsound bonk.mp3 Bonk`

![The sound settings](https://raw.githubusercontent.com/kejith/Scoopify/main/docs/store/2-sounds.jpg)

## Less noise

Set a cooldown or a chance for the sound, and mute it in raids, in dungeons or outside of combat. In a group, only crits on your target that fit your class and your casts count, as far as the game tells. You can change that to all crits on your target.

![The filters](https://raw.githubusercontent.com/kejith/Scoopify/main/docs/store/3-filters.jpg)

## Colors

![The three color schemes](https://raw.githubusercontent.com/kejith/Scoopify/main/docs/store/4-themes.jpg)

## What it counts

Scoopify counts how often you crit, not how hard: WoW: Forever does not tell addons the amount of a hit, nor who landed it. Damage crits count on your current target, so a crit of somebody else on the same target can count as yours. In a group the filter above compares each crit with your class and casts.

## Good to know

- `/scoop menu` opens the settings, `/scoop ui` shows or hides the counter, `/scoop` lists the other commands
- English and German
- Found a bug? Please report it on [GitHub](https://github.com/kejith/Scoopify/issues)

Inspired by the original **Scoops** addon by VVoidWalkerr, with the classic Scoops sound from [vassilly](https://www.twitch.tv/vassilly).

*The pictures are rendered from the addon's own interface code, with made-up characters and numbers.*
