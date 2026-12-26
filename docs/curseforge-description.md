![Scoopify](https://raw.githubusercontent.com/kejith/Scoopify/main/docs/store/banner.jpg)

**Scoopify plays a sound for your critical hits and heals and counts them**, per character and for the whole account. For WoW: Forever, Classic and Retail.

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

Set a cooldown or a chance, and mute the sound in raids, in dungeons or outside of combat. In a group, only crits that match your class and your casts count.

![The filters](https://raw.githubusercontent.com/kejith/Scoopify/main/docs/store/3-filters.jpg)

## Colors

![The three color schemes](https://raw.githubusercontent.com/kejith/Scoopify/main/docs/store/4-themes.jpg)

## More on Classic

Forever and Retail do not let addons read the combat log. There Scoopify counts by the combat events of your target. On Forever it cannot learn how hard you hit, so there are no records. On the Classic clients it reads the combat log and can do more:

- Your best damage and heal crit, and the best crit and normal hit of every spell, also in the tooltip of the spell
- A banner for every new record, with an optional sound, a screenshot and a message to say, party, raid or guild after the fight
- Your crit rate and streaks
- Filters by minimum amount, spell and target, and for ticks, auto-attacks, pets and overheal

![Record banners and the record in a spell tooltip](https://raw.githubusercontent.com/kejith/Scoopify/main/docs/store/5-classic.jpg)

## Good to know

- `/scoop menu` opens the settings, `/scoop ui` shows or hides the counter, `/scoop` lists the other commands
- English and German
- Found a bug? Please report it on [GitHub](https://github.com/kejith/Scoopify/issues)

Inspired by the original **Scoops** addon by VVoidWalkerr, with the classic Scoops sound from [vassilly](https://www.twitch.tv/vassilly).

*The pictures are rendered from the addon's own interface code, with made-up characters and numbers.*
