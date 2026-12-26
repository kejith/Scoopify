"""A short fight of a made-up paladin, played through the events of the game.

Forever keeps the combat log from addons and the amount of a crit secret (seen in the game on 2026-12-26): the addon counts
UNIT_COMBAT there. The pictures show exactly that client, so nothing appears in them that a player of Forever does not get.

Nothing here comes from a real account: the names are invented and the numbers are round guesses.
"""
import sys

import paint
from simclient import SimClient

sys.path.insert(0, str(paint.ROOT / "tests"))
from test_addon import load_addon, new_runtime  # noqa: E402

SAVED = """
ScoopifyDB = {
    schemaVersion = 4, showUI = true, uiWidth = 270, soundMode = "random",
    totalScoops = 9871, totalDamageScoops = 8046, totalHealScoops = 1825,
    soundPool = { scoops_classic = true, wow_coin = true, wow_quest = true, wow_epicloot = true },
    healSoundId = "wow_coin",
    customSounds = { { id = "custom_bonk", name = "Bonk", kind = "file", path = "Interface\\\\AddOns\\\\Scoopify\\\\sounds\\\\bonk.mp3" } },
    characters = {
        ["Mirelle-Ravenhold"] = { name = "Mirelle", realm = "Ravenhold", classFile = "MAGE", scoops = 4312, damageScoops = 4312, healScoops = 0 },
        ["Tovik-Ravenhold"] = { name = "Tovik", realm = "Ravenhold", classFile = "ROGUE", scoops = 1958, damageScoops = 1958, healScoops = 0 },
        ["Aldren-Ravenhold"] = { name = "Aldren", realm = "Ravenhold", classFile = "PALADIN", currentScoops = 34, currentDamageScoops = 18, currentHealScoops = 16, scoops = 3601, damageScoops = 1776, healScoops = 1825 },
    },
}
"""
SETUP = """
TEST_CHAR_NAME, TEST_CHAR_REALM, TEST_CHAR_CLASS, TEST_CHAR_GUID = "Aldren", "Ravenhold", "PALADIN", "Player-1-00000001"
function GetTime() return TEST_TIME end
function time() return 1797800000 end
RAID_CLASS_COLORS.PALADIN = { r = 0.96, g = 0.55, b = 0.73 }
RAID_CLASS_COLORS.ROGUE = { r = 1.0, g = 0.96, b = 0.41 }
FireEvent = Sim.Fire
"""


class Scoopify(SimClient):
    def __init__(self, scheme="classic", **saved):
        lua = new_runtime("enUS", SAVED)
        lua.execute(f'ScoopifyDB.colorScheme = "{scheme}"')
        for key, value in saved.items():
            lua.execute(f"ScoopifyDB.{key} = {value}")
        super().__init__(lua, load_addon, SETUP)
        self.clock = 100.0

    def tick(self, seconds):
        self.clock += seconds
        self.run(f"TEST_TIME = {self.clock}; RunTimers()")

    def fight(self):
        """A short session on Forever."""
        for heal in (False, True, False, True, False, False):
            unit, action = ("player", "HEAL") if heal else ("target", "WOUND")
            self.run(f'FireEvent("UNIT_COMBAT", "{unit}", "{action}", "CRITICAL", {{ __secret = true }}, 2)')
            self.tick(8)
        self.run("NS.UI.flashOverlay:Hide()")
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
