#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = ["lupa>=2.0", "pillow", "numpy"]
# ///
"""Paints the banner and the pictures for the project page into docs/store.

    uv run scripts/store_images.py            renew the pictures that look different now
    uv run scripts/store_images.py --check    only say which ones would change

The interface is the addon's own code running in a simulated client (scripts/store), with made-up characters and numbers.
Icons and the font of the game come from a local export in build/gameart: see docs/curseforge.md. Scenery and banner are
original.
"""
import pathlib
import sys

from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / "store"))
import gallery  # noqa: E402
import paint  # noqa: E402
from scene import Scoopify  # noqa: E402

HUD, TIP = "ScoopifyCounterFrame", "GameTooltip"
EVERYTHING = {"showRecords": "true", "showCharTotal": "true", "showAccountTotal": "true"}


def banner():
    lines = ["Every critical hit gets its sound and its place", "in the count, for each of your characters"]
    return gallery.banner("SCOOPIFY", lines, Image.open(paint.ROOT / "logo.png"), 17, (0.86, 0.38, 0.27))


def hud():
    s = Scoopify().fight()
    s.run(f"{HUD}.scripts.OnEnter({HUD})")
    width, height = s.size(TIP)
    scale = min(1.3, 630 / height)
    s.place(HUD, 90, 250, 2.1)
    s.chat(90, 400, 1.6, 470, 6)
    s.place(TIP, gallery.UNITS[0] - 90 - width * scale, 118, scale)
    return gallery.picture("Every crit counts", "A small counter for damage and heals. Hover it for the totals and your other characters", 7, (0.08, 0.72, 0.1), [s])


def records():
    saved = EVERYTHING | {"showStreak": "true", "uiWidth": "300"}
    s, heal = (Scoopify(combat_log=True, **saved).evening() for _ in range(2))
    heal.cast(19750, 583, True, "Thera")
    s.cast(19750, 583, True, "Thera")
    s.cast(20473, 641, True, "Scarlet Sorcerer")
    s.place("ScoopifyRecordBanner", 90, 170, 1.9)
    s.place(HUD, 90, 560, 1.9)
    heal.place("ScoopifyRecordBanner", 90, 330, 1.9)
    heal.run(f"{HUD}:Hide()")
    s.run("NS.UI.flashOverlay:Hide()")
    s.spell_tooltip(20473, [
        'AddDoubleLine("225 Mana", "20 yd range", 1, 1, 1, 1, 1, 1)',
        'AddDoubleLine("Instant", "30 sec cooldown", 1, 1, 1, 1, 1, 1)',
        'AddLine("Blasts the target with Holy energy, causing Holy damage to an enemy, or healing to an ally.", 1, 0.82, 0, true)',
    ])
    s.place(TIP, 790, 230, 1.75)
    return gallery.picture("On Classic: records per spell", "Where addons may read the combat log, a new record gets a banner and a line in the tooltip of the spell", 29, (0.93, 0.32, 0.1), [s, heal])


def settings(section, x=None, scale=1.12, height=570):
    s = Scoopify()
    s.run(f"{HUD}:Hide()")
    s.settings((gallery.UNITS[0] - 600 * scale) / 2 if x is None else x, 116, 600, height, scale, section)
    return s


def sounds():
    s = settings("SEC_SOUNDS", x=130)
    s.run("""
        for _, f in ipairs(ScoopifyConfigScrollFrame.scrollChild.children) do
            if f:IsShown() and f.fonts and f:GetText() == NS.L.SND_WOW_EPICLOOT then f:Click() end
        end
        assert(ScoopifySoundPopupMenu:IsShown(), "the sound list did not open")
        ScoopifySoundPopupMenu.rows[7].scripts.OnEnter(ScoopifySoundPopupMenu.rows[7])
    """)
    s.place("ScoopifySoundPopupMenu", 860, 200, 1.5)
    return gallery.picture("Your sound for every crit", "One sound, a random one or one per character, and another for heals. Add your own files", 41, (0.93, 0.7, 0.11), [s])


def filters():
    return gallery.picture("Only the crits you want to hear", "Cooldown, chance, silence in raids or dungeons. On Classic also by amount, spell, target, ticks and pets", 23, (0.08, 0.62, 0.09), [settings("SEC_FILTERS", scale=1.42, height=440)])


def themes():
    clients = []
    for n, scheme in enumerate(("classic", "velvet_rose", "vivid_rose")):
        s = Scoopify(scheme, **EVERYTHING | {"showRecords": "false"}).fight()
        s.run(f"{HUD}.scripts.OnEnter({HUD})")
        width, height = s.size(TIP)
        middle = gallery.UNITS[0] * (2 * n + 1) / 6
        s.place(HUD, middle - s.size(HUD)[0] * 1.32 / 2, 170, 1.32)
        scale = min(1.15, 470 / height)
        s.place(TIP, middle - width * scale / 2, 285, scale)
        clients.append(s)
    return gallery.picture("Three color schemes", "Classic, Velvet Rose and Vivid Rose, and every line of the counter can be switched off", 53, (0.34, 0.62, 0.08), clients)


if __name__ == "__main__":
    gallery.main({"banner": banner, "1-counter": hud, "2-sounds": sounds, "3-filters": filters, "4-themes": themes, "5-classic": records})
