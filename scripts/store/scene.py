"""One evening of a made-up paladin, played through the events of the game.

Forever and Retail keep the combat log from addons and the amount of a crit secret: there the addon counts UNIT_COMBAT and
knows no records, because the game's statistics "largest hit" and "largest heal" stay empty (seen on Forever on
2026-12-26). That is `fight`. The Classic clients give it the combat log: `evening`.

Nothing here comes from a real account: the names are invented and the numbers are round guesses. A fixed seed keeps the
pictures the same from one run to the next.
"""
import random
import sys

import paint
from simclient import SimClient

sys.path.insert(0, str(paint.ROOT / "tests"))
from test_addon import load_addon, new_runtime  # noqa: E402

SEED = 11
HERO = "Aldren"
FOES = ["Scarlet Sorcerer", "Scarlet Myrmidon", "Scarlet Defender", "Scarlet Chaplain"]
FRIENDS = ["Oswin", "Thera", "Lunet", HERO]
# id: name, heal, usual amount, icon (FileDataID)
SPELLS = {
    20473: ("Holy Shock", False, 260, 135972),
    19750: ("Flash of Light", True, 310, 135907),
}
SAVED = """
ScoopifyDB = {
    schemaVersion = 4, showUI = true, uiWidth = 270, soundMode = "random",
    totalScoops = 9871, totalDamageScoops = 8046, totalHealScoops = 1825,
    recordPlayer = 1874, recordChar = "Mirelle", recordHeal = 566, recordHealChar = "Aldren",
    soundPool = { scoops_classic = true, wow_coin = true, wow_quest = true, wow_epicloot = true },
    recordSoundId = "wow_epicloot", healSoundId = "wow_coin",
    customSounds = { { id = "custom_bonk", name = "Bonk", kind = "file", path = "Interface\\\\AddOns\\\\Scoopify\\\\sounds\\\\bonk.mp3" } },
    characters = {
        ["Mirelle-Ravenhold"] = { name = "Mirelle", realm = "Ravenhold", classFile = "MAGE", scoops = 4312, damageScoops = 4312, healScoops = 0, record = 1874, recordHeal = 0 },
        ["Tovik-Ravenhold"] = { name = "Tovik", realm = "Ravenhold", classFile = "ROGUE", scoops = 1958, damageScoops = 1958, healScoops = 0, record = 633, recordHeal = 0 },
        ["Aldren-Ravenhold"] = { name = "Aldren", realm = "Ravenhold", classFile = "PALADIN", currentScoops = 34, currentDamageScoops = 18, currentHealScoops = 16, scoops = 3601, damageScoops = 1776, healScoops = 1825, record = 548, recordHeal = 566, bestStreak = 12,
            spellRecords = {
                ["Holy Shock"] = { crit = 548, critTarget = "Scarlet Chaplain", normal = 297, normalTarget = "Scarlet Defender", spellID = 20473 },
                ["Flash of Light"] = { crit = 566, critTarget = "Oswin", normal = 401, normalTarget = "Thera", spellID = 19750, isHeal = true },
            } },
    },
}
"""
SETUP = """
TEST_CHAR_NAME, TEST_CHAR_REALM, TEST_CHAR_CLASS, TEST_CHAR_GUID = "Aldren", "Ravenhold", "PALADIN", "Player-1-00000001"
function GetTime() return TEST_TIME end
function time() return 1797800000 end
RAID_CLASS_COLORS.PALADIN = { r = 0.96, g = 0.55, b = 0.73 }
RAID_CLASS_COLORS.ROGUE = { r = 1.0, g = 0.96, b = 0.41 }
FireEvent, spells = Sim.Fire, {}
C_Spell.GetSpellTexture = function(id) return spells[id].icon end
C_Spell.GetSpellName = function(id) return spells[id].name end
Enum, spellHooks = { TooltipDataType = { Spell = 1 } }, {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) spellHooks[#spellHooks + 1] = fn end }
"""


class Scoopify(SimClient):
    def __init__(self, scheme="classic", combat_log=False, **saved):
        lua = new_runtime("enUS", SAVED, cleu_restricted=not combat_log)
        if not combat_log:
            lua.execute("""
                ScoopifyDB.recordPlayer, ScoopifyDB.recordChar, ScoopifyDB.recordHeal, ScoopifyDB.recordHealChar = 0, "", 0, ""
                for _, c in pairs(ScoopifyDB.characters) do c.record, c.recordHeal, c.spellRecords = 0, 0, nil end
            """)
        lua.execute(f'ScoopifyDB.colorScheme = "{scheme}"')
        for key, value in saved.items():
            lua.execute(f"ScoopifyDB.{key} = {value}")
        setup = SETUP + "\n".join(f'spells[{i}] = {{ name = "{name}", icon = {icon} }}' for i, (name, _, _, icon) in SPELLS.items())
        super().__init__(lua, load_addon, setup)
        self.random = random.Random(SEED)
        self.clock = 100.0

    def tick(self, seconds):
        self.clock += seconds
        self.run(f"TEST_TIME = {self.clock}; RunTimers()")

    def cast(self, spell, amount, crit, target):
        """A line of the combat log, as the game reports it."""
        name, heal, _, _ = SPELLS[spell]
        tail = f"{amount}, 0, 0, {str(crit).lower()}, false, false, false" if heal else f"{amount}, 0, 2, nil, nil, nil, {str(crit).lower()}"
        self.run(
            f'TEST_CLEU_EVENT = {{ {self.clock}, "{"SPELL_HEAL" if heal else "SPELL_DAMAGE"}", false, TEST_CHAR_GUID, "{HERO}", 1297, 0, "", "{target}", 0, 0, '
            f'{spell}, "{name}", 2, {tail} }}; FireEvent("COMBAT_LOG_EVENT_UNFILTERED")'
        )
        self.tick(1.5)

    def fight(self):
        """A short session on Forever."""
        for heal in (False, True, False, True, False, False):
            unit, action = ("player", "HEAL") if heal else ("target", "WOUND")
            self.run(f'FireEvent("UNIT_COMBAT", "{unit}", "{action}", "CRITICAL", {{ __secret = true }}, 2)')
            self.tick(8)
        self.run("if NS.UI.recordBanner then NS.UI.recordBanner:Hide() end; NS.UI.flashOverlay:Hide()")
        return self

    def chat(self, x, y, scale, width, last):
        """The last lines the addon wrote into the chat."""
        self.run(f"""
            local chat = CreateFrame("Frame", "Chat", UIParent)
            chat:SetSize({width}, {last} * 17 + 14)
            local back = chat:CreateTexture(nil, "BACKGROUND")
            back:SetAllPoints()
            back:SetColorTexture(0, 0, 0, 0.55)
            for n = 1, {last} do
                local line = chat:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
                line:SetPoint("TOPLEFT", 9, -7 - (n - 1) * 17)
                line:SetWordWrap(false)
                line:SetText(TEST_LOGS[#TEST_LOGS - {last} + n])
            end
        """)
        self.place("Chat", x, y, scale)

    def evening(self, casts=147):
        """A session that ends with a small streak."""
        r = self.random
        for _ in range(casts):
            spell = r.choice(list(SPELLS))
            _, heal, usual, _ = SPELLS[spell]
            crit = r.random() < 0.24
            amount = round(usual * r.uniform(0.88, 1.1) * (1.5 if crit else 1))
            self.cast(spell, amount, crit, r.choice(FRIENDS if heal else FOES))
        for spell, amount in ((20473, 402), (19750, 455), (20473, 391)):
            self.cast(spell, amount, True, "Oswin" if spell == 19750 else FOES[1])
        self.tick(10)
        self.run("if NS.UI.recordBanner then NS.UI.recordBanner:Hide() end; NS.UI.flashOverlay:Hide()")
        return self

    def spell_tooltip(self, spell, lines):
        """The game's tooltip of a spell with what the addon adds to it."""
        self.run(f'GameTooltip:SetOwner(UIParent); GameTooltip:SetText("{SPELLS[spell][0]}", 1, 1, 1)')
        for line in lines:
            self.run(f"GameTooltip:{line}")
        self.run(f"for _, fn in ipairs(spellHooks) do fn(GameTooltip, {{ id = {spell} }}) end; GameTooltip:Show()")

    def settings(self, x, y, width, height, scale, section):
        """The settings page in a plain window, scrolled to a section. In the game it is part of the options."""
        self.run(f"""
            local box = CreateFrame("Frame", "OptionsBox", UIParent, "TooltipBackdropTemplate")
            box:SetSize({width}, {height})
            box:SetBackdropColor(0.05, 0.05, 0.06, 0.97)
            ScoopifyConfigPanel:SetParent(box)
            ScoopifyConfigPanel:SetPoint("TOPLEFT", 8, -8)
            ScoopifyConfigPanel:SetPoint("BOTTOMRIGHT", -8, 8)
            ScoopifyConfigPanel:SetFrameLevel(box:GetFrameLevel() + 1)
            NS.Options:Refresh()
            -- The section's header goes to the upper edge.
            local scroll, top = ScoopifyConfigScrollFrame
            for _, o in ipairs(scroll.scrollChild.regions) do
                if o.kind == "FontString" and o:GetText() == NS.L.{section} then top = -select(5, o:GetPoint()) end
            end
            scroll:SetVerticalScroll(math.min(top - 8, scroll:GetVerticalScrollRange()))
        """)
        self.place("OptionsBox", x, y, scale)
