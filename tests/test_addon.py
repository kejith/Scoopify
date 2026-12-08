# /// script
# requires-python = ">=3.11"
# dependencies = ["lupa>=2.0"]
# ///
"""Tests for Scoopify without the game: runs the addon in Lua 5.4 against a stubbed WoW API.

    uv run tests/test_addon.py
"""

import os
from lupa.lua54 import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
TOC_FILE = os.path.join(ROOT, "Scoopify.toc")


def read_file(relpath):
    with open(os.path.join(ROOT, relpath), encoding="utf-8") as f:
        return f.read()


def toc_lua_files():
    files = []
    with open(TOC_FILE, encoding="utf-8") as f:
        for line in f:
            stripped = line.strip()
            if stripped and not stripped.startswith("#"):
                files.append(stripped.replace("\\", "/"))
    return files


def make_env(locale="deDE", pre_db_lua=None, cleu_restricted=True):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(r"""
    _G.TEST_LOGS = {}
    _G.TEST_PLAYED = {}
    _G.TEST_TIMERS = {}
    _G.TEST_TIME = 100.0
    _G.TEST_CHAR_NAME = "Alpha"
    _G.TEST_CHAR_REALM = "Everlook"
    _G.TEST_CHAR_CLASS = "WARRIOR"
    _G.TEST_CHAR_GUID = "Player-1234-00000001"
    _G.TEST_IN_COMBAT = true
    _G.TEST_IN_GROUP = false
    _G.TEST_TARGET_IS_PLAYER = true
    _G.TEST_TARGET_IS_SELF = false
    _G.TEST_TARGET_IS_FRIEND = false
    _G.TEST_TARGET_EXISTS = true
    _G.TEST_CLEU_RESTRICTED = true
    _G.TEST_CLEU_EVENT = nil
    _G.TEST_FRAMES = {}
    _G.TEST_EVENT_FRAMES = {}
    _G.TEST_TOOLTIP_LINES = {}

    function print(...)
        local parts = {}
        for i = 1, select("#", ...) do
            parts[i] = tostring(select(i, ...))
        end
        table.insert(_G.TEST_LOGS, table.concat(parts, " "))
    end

    unpack = table.unpack
    YES = "Yes"
    NO = "No"
    StaticPopupDialogs = {}
    function StaticPopup_Show(name, arg1)
        _G.TEST_LAST_POPUP = { name = name, arg1 = arg1 }
    end

    RAID_CLASS_COLORS = {
        WARRIOR = { r = 0.78, g = 0.61, b = 0.43 },
        MAGE = { r = 0.25, g = 0.78, b = 0.92 },
    }
    SOUNDKIT = {
        LOOT_WINDOW_COIN_SOUND = 120,
        READY_CHECK = 8960,
        RAID_WARNING = 8959,
        IG_QUEST_LIST_COMPLETE = 878,
        UI_EPICLOOT_TOAST = 31578,
        MAP_PING = 3175,
        ALARM_CLOCK_WARNING_3 = 12889,
        PVP_THROUGH_QUEUE = 8459,
    }

    function GetTime() return _G.TEST_TIME end
    function time() return 1700000000 end
    function UnitFullName() return _G.TEST_CHAR_NAME, _G.TEST_CHAR_REALM end
    function UnitName() return _G.TEST_CHAR_NAME end
    function GetNormalizedRealmName() return _G.TEST_CHAR_REALM end
    function GetRealmName() return _G.TEST_CHAR_REALM end
    function UnitClass() return _G.TEST_CHAR_CLASS, _G.TEST_CHAR_CLASS end
    function UnitGUID() return _G.TEST_CHAR_GUID end
    function UnitAffectingCombat() return _G.TEST_IN_COMBAT end
    function IsInGroup() return _G.TEST_IN_GROUP end
    function UnitIsUnit(a, b)
        if a == b then return true end
        if (a == "target" and b == "player") or (a == "player" and b == "target") then
            return _G.TEST_TARGET_IS_SELF == true
        end
        if a == "targettarget" and b == "player" then
            return _G.TEST_TARGET_IS_PLAYER == true
        end
        return false
    end
    function UnitIsFriend(a, b) return _G.TEST_TARGET_IS_FRIEND == true end
    function UnitExists() return _G.TEST_TARGET_EXISTS end
    function IsShiftKeyDown() return false end
    function IsControlKeyDown() return _G.TEST_CTRL_DOWN == true end

    function issecretvalue(v)
        return type(v) == "table" and v.__secret == true
    end

    function PlaySound(kit, channel)
        table.insert(_G.TEST_PLAYED, { kind = "kit", kit = kit, channel = channel })
        return true, 1
    end

    function PlaySoundFile(path, channel)
        table.insert(_G.TEST_PLAYED, { kind = "file", path = path, channel = channel })
        if path:find("missing") then return false end
        return true, 2
    end

    C_Timer = {
        After = function(delay, fn)
            table.insert(_G.TEST_TIMERS, { delay = delay, fn = fn })
        end
    }

    C_Texture = {
        GetAtlasInfo = function(name)
            return { width = 32, height = 32, file = 1 }
        end
    }

    C_CombatLog = {
        IsCombatLogRestricted = function() return _G.TEST_CLEU_RESTRICTED end,
        GetCurrentEventInfo = function()
            if _G.TEST_CLEU_EVENT then
                return table.unpack(_G.TEST_CLEU_EVENT, 1, 21)
            end
        end,
    }

    SlashCmdList = {}

    local function MakeWidget(wtype, name, parent, template)
        local w = {
            _type = wtype,
            _name = name,
            _shown = true,
            _width = 100,
            _height = 24,
            _text = "",
            _checked = false,
            _scripts = {},
            _events = {},
            _alpha = 1,
        }
        function w:SetSize(x, y) self._width = x; self._height = y end
        function w:SetWidth(x) self._width = x end
        function w:SetHeight(y) self._height = y end
        function w:GetHeight() return self._height end
        function w:GetWidth() return self._width end
        function w:SetPoint(...) self._point = { ... } end
        function w:ClearAllPoints() end
        function w:GetPoint() return "CENTER", nil, "CENTER", 10, 20 end
        function w:SetAllPoints() end
        function w:SetMovable() end
        function w:SetResizable() end
        function w:SetResizeBounds(...) end
        function w:StartSizing(...) end
        function w:EnableMouse() end
        function w:RegisterForDrag() end
        function w:SetClampedToScreen() end
        function w:SetBackdrop() end
        function w:SetBackdropColor(...) self._bg = { ... } end
        function w:SetBackdropBorderColor(...) self._border = { ... } end
        function w:SetFrameStrata() end
        function w:SetFrameLevel(lvl) self._level = lvl end
        function w:GetFrameLevel() return self._level or 1 end
        function w:SetAlpha(a) self._alpha = a end
        function w:SetAtlas(name) self._atlas = name end
        function w:SetTexture(tex) self._texture = tex end
        function w:SetTexCoord(...) end
        function w:SetVertexColor(...) end
        function w:SetBlendMode(...) end
        function w:SetNormalAtlas(a) self._normalAtlas = a end
        function w:SetPushedAtlas(a) self._pushedAtlas = a end
        function w:SetHighlightAtlas(a) self._highlightAtlas = a end
        function w:SetNormalTexture(t) self._normalTex = t end
        function w:SetDisabledTexture(t) self._disabledTex = MakeWidget("Texture", nil, self) end
        function w:GetDisabledTexture() return self._disabledTex end
        function w:SetPushedTexture(t) self._pushedTex = t end
        function w:SetHighlightTexture(t) self._highlightTex = t end
        function w:SetMotionScriptsWhileDisabled() end
        function w:SetDesaturated(v) self._desat = v end
        function w:SetEnabled(v) self._enabled = v end
        function w:SetStatusBarTexture(t) self._barTex = t end
        function w:SetStatusBarColor(...) self._barColor = { ... } end
        function w:SetMinMaxValues(lo, hi) self._min = lo; self._max = hi end
        function w:SetValue(v) self._val = v end
        function w:Show() self._shown = true; if self._scripts.OnShow then self._scripts.OnShow(self) end end
        function w:Hide() self._shown = false; if self._scripts.OnHide then self._scripts.OnHide(self) end end
        function w:IsShown() return self._shown end
        function w:SetText(t) self._text = tostring(t or "") end
        function w:GetText() return self._text end
        function w:SetFont(...) end
        function w:GetFont() return "Fonts\\FRIZQT__.TTF", 12, "" end
        function w:SetFontObject(...) end
        function w:SetTextColor(...) end
        function w:SetJustifyH(...) end
        function w:SetWordWrap(...) end
        function w:GetStringWidth() return #self._text * 7 end
        function w:SetColorTexture(...) end
        function w:SetChecked(v) self._checked = v and true or false end
        function w:GetChecked() return self._checked end
        function w:SetAutoFocus() end
        function w:ClearFocus() end
        function w:SetScrollChild(c) self._child = c end
        function w:StartMoving() end
        function w:StopMovingOrSizing() end
        function w:SetScript(ev, fn) self._scripts[ev] = fn end
        function w:RegisterEvent(ev)
            self._events[ev] = true
            _G.TEST_EVENT_FRAMES[self] = true
        end
        function w:RegisterUnitEvent(ev, unit)
            self._events[ev] = true
            _G.TEST_EVENT_FRAMES[self] = true
        end
        function w:CreateFontString(fn, layer, tmpl)
            return MakeWidget("FontString", fn, self, tmpl)
        end
        function w:CreateTexture(tn, layer)
            return MakeWidget("Texture", tn, self)
        end
        if wtype == "CheckButton" then
            w.Text = MakeWidget("FontString", nil, w)
        end
        if name then _G[name] = w end
        table.insert(_G.TEST_FRAMES, w)
        return w
    end

    UIParent = MakeWidget("Frame", "UIParent")
    function CreateFrame(wtype, name, parent, template)
        return MakeWidget(wtype, name, parent, template)
    end

    GameTooltip = {
        SetOwner = function() end,
        ClearLines = function() _G.TEST_TOOLTIP_LINES = {} end,
        SetText = function(_, text) _G.TEST_TOOLTIP_LINES = { tostring(text) } end,
        AddLine = function(_, text) table.insert(_G.TEST_TOOLTIP_LINES, tostring(text)) end,
        AddDoubleLine = function(_, l, r) table.insert(_G.TEST_TOOLTIP_LINES, tostring(l) .. " " .. tostring(r)) end,
        Show = function() end,
        Hide = function() end,
    }

    Settings = {
        RegisterCanvasLayoutCategory = function(frame, name)
            return { ID = 42, GetID = function(self) return self.ID end, frame = frame, name = name }
        end,
        RegisterAddOnCategory = function(cat) _G.TEST_SETTINGS_CAT = cat end,
        OpenToCategory = function(id) _G.TEST_OPENED_CAT = id end,
    }

    function FireEvent(ev, ...)
        for f in pairs(_G.TEST_EVENT_FRAMES) do
            if f._events[ev] and f._scripts.OnEvent then
                f._scripts.OnEvent(f, ev, ...)
            end
        end
    end

    function RunTimers()
        local pending = _G.TEST_TIMERS
        _G.TEST_TIMERS = {}
        for _, t in ipairs(pending) do
            t.fn()
        end
    end
    """)

    lua.execute(f'function GetLocale() return "{locale}" end')
    lua.execute(f'_G.TEST_CLEU_RESTRICTED = {"true" if cleu_restricted else "false"}')

    if pre_db_lua:
        lua.execute(pre_db_lua)

    ns = lua.table()
    for fname in toc_lua_files():
        src = read_file(fname)
        chunk = lua.eval(f"function(...) {src}\nend")
        chunk("Scoopify", ns)

    lua.execute('FireEvent("ADDON_LOADED", "Scoopify")')
    lua.execute('FireEvent("PLAYER_LOGIN")')
    return lua, ns


def test_toc_files_exist():
    files = toc_lua_files()
    assert files == ["Locales.lua", "Sounds.lua", "Scoopify.lua", "UI.lua", "Options.lua"]
    for f in files:
        assert os.path.isfile(os.path.join(ROOT, f)), f"Missing TOC file: {f}"
    assert os.path.isfile(os.path.join(ROOT, "sounds", "crit.mp3")), "Missing sounds/crit.mp3"
    assert os.path.isfile(os.path.join(ROOT, "Media", "Icon.tga")), "Missing Media/Icon.tga"
    print("PASS: test_toc_files_exist")


def test_counters_and_resets():
    lua, ns = make_env(
        locale="deDE",
        pre_db_lua="""
        ScoopifyDB = {
            active = true,
            chat = true,
            showUI = true,
            color = "|cffFF00AA",
            uiPoint = "TOPLEFT",
            uiRelativePoint = "TOPLEFT",
            uiX = 123,
            uiY = -45,
            totalScoops = 250,
            recordPlayer = 1850,
            channel = "SFX",
        }
        """,
    )
    db = lua.globals().ScoopifyDB
    assert db.totalScoops == 250
    assert db.totalDamageScoops == 250
    assert db.totalHealScoops == 0
    assert db.recordPlayer == 1850
    assert db.channel == "SFX"
    assert db.color == "|cffFF00AA"

    # Batched crits + sound throttle
    lua.execute('_G.TEST_TIME = 101.0; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 1200)')
    lua.execute('_G.TEST_TIME = 101.05; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 2100)')
    assert len(lua.globals().TEST_PLAYED) == 1

    lua.execute("RunTimers()")
    assert db.totalScoops == 252
    assert db.characters["Alpha-Everlook"].scoops == 2
    assert db.characters["Alpha-Everlook"].currentScoops == 2
    assert db.characters["Alpha-Everlook"].record == 2100
    assert db.recordPlayer == 2100
    assert db.recordChar == "Alpha"
    assert ns.sessionScoops == 2

    # Reset current counter only: keeps both character total and account total!
    ns.ResetCurrent(ns)
    assert db.characters["Alpha-Everlook"].currentScoops == 0
    assert ns.sessionScoops == 0
    assert db.characters["Alpha-Everlook"].scoops == 2, "Char total must survive current reset"
    assert db.characters["Alpha-Everlook"].record == 2100, "Char record must survive current reset"
    assert db.totalScoops == 252, "Account total must survive current reset"
    assert db.recordPlayer == 2100, "Account record must survive current reset"

    # Secret value amount should still count crit safely
    lua.execute('_G.TEST_TIME = 102.0; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true })')
    lua.execute("RunTimers()")
    assert db.totalScoops == 253
    assert db.characters["Alpha-Everlook"].scoops == 3
    assert db.characters["Alpha-Everlook"].currentScoops == 1

    # Second character
    lua.execute('_G.TEST_CHAR_NAME = "Beta"; _G.TEST_CHAR_CLASS = "MAGE"; _G.TEST_TIME = 103.0')
    lua.execute('FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 900)')
    lua.execute("RunTimers()")
    assert db.totalScoops == 254
    assert db.characters["Beta-Everlook"].scoops == 1
    assert db.characters["Alpha-Everlook"].scoops == 3

    sorted_chars = ns.GetSortedCharacters(ns)
    assert sorted_chars[1].name == "Alpha" and sorted_chars[1].scoops == 3
    assert sorted_chars[2].name == "Beta" and sorted_chars[2].scoops == 1

    # Reset single character keeps global total
    ns.ResetCharacter(ns)
    assert db.characters["Beta-Everlook"].scoops == 0
    assert db.characters["Beta-Everlook"].record == 0
    assert db.totalScoops == 254
    assert db.characters["Alpha-Everlook"].scoops == 3

    # Reset all keeps per-character sound preference
    db.characters["Alpha-Everlook"].soundId = "wow_coin"
    ns.ResetAll(ns)
    assert db.totalScoops == 0
    assert db.recordPlayer == 0
    assert db.characters["Alpha-Everlook"].scoops == 0
    assert db.characters["Alpha-Everlook"].soundId == "wow_coin"
    print("PASS: test_counters_and_resets")


def test_sounds_modes_and_custom():
    lua, ns = make_env(locale="enUS")
    db = lua.globals().ScoopifyDB
    played = lua.globals().TEST_PLAYED

    # Single mode default -> sounds/crit.mp3
    lua.execute('_G.TEST_TIME = 105.0; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 500)')
    lua.execute("RunTimers()")
    assert played[1].kind == "file" and played[1].path.endswith("Scoopify\\sounds\\crit.mp3")

    # Special record sound
    db.recordSoundId = "wow_epicloot"
    lua.execute('_G.TEST_TIME = 106.0; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 999)')
    lua.execute("RunTimers()")
    assert played[2].kind == "kit" and played[2].kit == 31578

    # Per-character sound mode
    db.soundMode = "per_char"
    db.characters["Alpha-Everlook"].soundId = "wow_ready"
    lua.execute('_G.TEST_TIME = 107.0; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 400)')
    lua.execute("RunTimers()")
    assert played[3].kind == "kit" and played[3].kit == 8960

    # Random pool avoids immediate repeats
    db.soundMode = "random"
    db.soundPool = lua.table_from({"wow_coin": True, "wow_ping": True})
    ns.Sounds.lastRandomId = None
    picks = [ns.Sounds.PickRandomSound(ns.Sounds).id for _ in range(6)]
    for i in range(1, len(picks)):
        assert picks[i] != picks[i - 1], f"Random pool repeated immediately: {picks}"

    # Custom sound file + SoundKit ID
    entry = ns.Sounds.AddCustom(ns.Sounds, "bonk.mp3", "Bonk")
    assert entry is not None and entry.path == "Interface\\AddOns\\Scoopify\\sounds\\bonk.mp3"
    assert db.soundPool[entry.id] is True

    kit_entry = ns.Sounds.AddCustom(ns.Sounds, "8959", "")
    assert kit_entry is not None and kit_entry.kind == "kit" and kit_entry.kit == 8959

    bad_entry, bad_err = ns.Sounds.AddCustom(ns.Sounds, "   ", "")
    assert bad_entry is None and bad_err is not None

    db.soundId = entry.id
    removed = ns.Sounds.RemoveCustom(ns.Sounds, entry.id)
    assert removed is not None
    assert db.soundId == "scoops_classic"
    print("PASS: test_sounds_modes_and_custom")


def test_cleu_and_group_filter():
    lua, ns = make_env(locale="enUS", cleu_restricted=False)
    db = lua.globals().ScoopifyDB
    assert ns.IsCLEUActive(ns) is True

    lua.execute("""
    _G.TEST_TIME = 110.0
    _G.TEST_CLEU_EVENT = {
        1, "SWING_DAMAGE", false, "Player-1234-00000001", "Alpha", 0, 0, "Creature-1", "Boar", 0, 0,
        777, 0, 1, 0, 0, 0, true, false, false, false
    }
    FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 777)
    RunTimers()
    """)
    assert db.totalScoops == 1
    assert db.recordPlayer == 777

    lua.execute("""
    _G.TEST_TIME = 111.0
    _G.TEST_CLEU_EVENT = {
        1, "SPELL_DAMAGE", false, "Player-9999-OTHER", "Other", 0, 0, "Creature-1", "Boar", 0, 0,
        133, "Fireball", 4, 2500, 0, 4, 0, 0, 0, true
    }
    FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
    RunTimers()
    """)
    assert db.totalScoops == 1

    lua2, _ = make_env(locale="enUS", cleu_restricted=True)
    db2 = lua2.globals().ScoopifyDB
    lua2.execute("""
    _G.TEST_IN_GROUP = true
    _G.TEST_TARGET_IS_PLAYER = false
    _G.TEST_TARGET_EXISTS = true
    _G.TEST_TIME = 120.0
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 600)
    RunTimers()
    """)
    assert db2.totalScoops == 0

    db2.groupFilter = "always"
    lua2.execute("""
    _G.TEST_TIME = 121.0
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 600)
    RunTimers()
    """)
    assert db2.totalScoops == 1
    print("PASS: test_cleu_and_group_filter")


def test_ui_options_and_slash():
    lua, ns = make_env(locale="deDE")
    db = lua.globals().ScoopifyDB

    # Test configurable HUD elements & responsive widths
    for cfg in (
        {"showCurrent": True, "showDamageBar": True, "showHealBar": True, "showRecords": True, "showCharTotal": True, "showAccountTotal": True},
        {"showCurrent": True, "showDamageBar": False, "showHealBar": False, "showRecords": False, "showCharTotal": True, "showAccountTotal": True},
        {"showCurrent": False, "showDamageBar": False, "showHealBar": False, "showRecords": False, "showCharTotal": False, "showAccountTotal": False},
    ):
        for k, v in cfg.items():
            db[k] = v
        for w in (170, 240, 340):
            ns.UI.frame.SetWidth(ns.UI.frame, w)
            ns.UI.Layout(ns.UI)
        ns.UI.Update(ns.UI)

    # Restore defaults & verify element visibility
    db.showCurrent = True
    db.showDamageBar = True
    db.showHealBar = True
    db.showRecords = False
    db.showCharTotal = True
    db.showAccountTotal = True
    db.lockUI = False
    ns.UI.Update(ns.UI)
    assert ns.UI.damageBar.IsShown(ns.UI.damageBar) is True
    assert ns.UI.healBar.IsShown(ns.UI.healBar) is True

    # Interactive horizontal resize saves width and hides grip when locked
    assert ns.UI.resizeButton.IsShown(ns.UI.resizeButton) is True
    ns.UI.resizeButton._scripts["OnMouseDown"](ns.UI.resizeButton, "LeftButton")
    ns.UI.frame.SetWidth(ns.UI.frame, 280)
    ns.UI.resizeButton._scripts["OnMouseUp"](ns.UI.resizeButton)
    assert db.uiWidth == 280

    db.lockUI = True
    ns.UI.Update(ns.UI)
    assert ns.UI.resizeButton.IsShown(ns.UI.resizeButton) is False
    db.lockUI = False
    ns.UI.Update(ns.UI)

    # Header buttons: toggle active, settings open, close, and reset current
    lua.execute("ScoopifyCounterFrame._scripts.OnEnter(ScoopifyCounterFrame)")
    assert len(lua.globals().TEST_TOOLTIP_LINES) >= 8

    ns.UI.toggleButton._scripts["OnClick"](ns.UI.toggleButton)
    assert db.active is False
    ns.UI.toggleButton._scripts["OnClick"](ns.UI.toggleButton)
    assert db.active is True
    ns.UI.Flash(ns.UI, True, "damage")
    ns.UI.Flash(ns.UI, False, "heal")

    ns.UI.settingsButton._scripts["OnClick"](ns.UI.settingsButton)
    assert lua.globals().TEST_OPENED_CAT == 42

    ns.UI.closeButton._scripts["OnClick"](ns.UI.closeButton)
    assert db.showUI is False
    db.showUI = True
    ns.UI.Update(ns.UI)

    # Header reset button resets current counter without touching totals
    lua.execute('_G.TEST_TIME = 150.0; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 450); RunTimers()')
    assert db.characters["Alpha-Everlook"].currentScoops == 1
    assert db.characters["Alpha-Everlook"].scoops == 1
    assert db.totalScoops == 1
    ns.UI.resetButton._scripts["OnClick"](ns.UI.resetButton)
    assert db.characters["Alpha-Everlook"].currentScoops == 0
    assert db.characters["Alpha-Everlook"].scoops == 1
    assert db.totalScoops == 1

    # Ctrl+Right-Click on HUD also resets current counter without touching totals
    lua.execute('_G.TEST_TIME = 150.5; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 450); RunTimers()')
    assert db.characters["Alpha-Everlook"].currentScoops == 1
    lua.execute('_G.TEST_CTRL_DOWN = true; ScoopifyCounterFrame._scripts.OnMouseUp(ScoopifyCounterFrame, "RightButton"); _G.TEST_CTRL_DOWN = false')
    assert db.characters["Alpha-Everlook"].currentScoops == 0
    assert db.characters["Alpha-Everlook"].scoops == 2
    assert db.totalScoops == 2

    ns.Options.Open(ns.Options)
    assert lua.globals().TEST_OPENED_CAT == 42
    ns.Options.Refresh(ns.Options)

    slash = lua.globals().SlashCmdList["SCOOPIFY"]
    slash("off")
    assert db.active is False
    slash("on")
    assert db.active is True
    slash("lock")
    assert db.lockUI is True
    slash("mode random")
    assert db.soundMode == "random"
    slash("addsound oof.ogg Oof Sound")
    assert len(db.customSounds) == 1
    assert db.customSounds[1].name == "Oof Sound"
    slash("stats")
    slash("test")
    # /scoop reset (bare) resets only current counter
    lua.execute('_G.TEST_TIME = 151.0; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 500); RunTimers()')
    assert db.characters["Alpha-Everlook"].currentScoops == 1
    assert db.totalScoops == 3
    slash("reset")
    assert db.characters["Alpha-Everlook"].currentScoops == 0
    assert db.characters["Alpha-Everlook"].scoops == 3
    assert db.totalScoops == 3
    slash("reset all")
    assert lua.globals().TEST_LAST_POPUP.name == "SCOOPIFY_CONFIRM_RESET_ALL"
    slash("reset all confirm")
    assert db.totalScoops == 0
    assert db.characters["Alpha-Everlook"].currentScoops == 0
    print("PASS: test_ui_options_and_slash")


def test_heal_and_damage_split():
    # 1) CLEU mode: separate SPELL_DAMAGE vs SPELL_HEAL / SPELL_PERIODIC_HEAL
    lua, ns = make_env(locale="deDE", cleu_restricted=False)
    db = lua.globals().ScoopifyDB
    played = lua.globals().TEST_PLAYED
    db.healSoundId = "wow_quest"

    lua.execute("""
    _G.TEST_TIME = 200.0
    _G.TEST_CLEU_EVENT = {
        1, "SPELL_DAMAGE", false, "Player-1234-00000001", "Alpha", 0, 0, "Creature-1", "Boar", 0, 0,
        133, "Fireball", 4, 1500, 0, 4, 0, 0, 0, true
    }
    FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
    RunTimers()

    _G.TEST_TIME = 201.0
    _G.TEST_CLEU_EVENT = {
        1, "SPELL_HEAL", false, "Player-1234-00000001", "Alpha", 0, 0, "Player-1234-00000001", "Alpha", 0, 0,
        2061, "Flash Heal", 2, 1800, 0, 0, true, false, false, false
    }
    FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
    RunTimers()
    """)
    c = db.characters["Alpha-Everlook"]
    assert db.totalScoops == 2
    assert db.totalDamageScoops == 1
    assert db.totalHealScoops == 1
    assert c.currentScoops == 2 and c.currentDamageScoops == 1 and c.currentHealScoops == 1
    assert c.damageScoops == 1 and c.healScoops == 1
    assert c.record == 1500 and c.recordHeal == 1800
    assert db.recordPlayer == 1500 and db.recordHeal == 1800
    # Second sound played should be the dedicated heal sound (wow_quest = 878)
    assert played[2].kind == "kit" and played[2].kit == 878

    # 2) UNIT_COMBAT restricted mode (WoW Forever): self-heal deduplication & group cast window
    lua2, ns2 = make_env(locale="enUS", cleu_restricted=True)
    db2 = lua2.globals().ScoopifyDB
    lua2.execute("""
    _G.TEST_TIME = 210.0
    _G.TEST_TARGET_IS_SELF = true
    _G.TEST_TARGET_IS_FRIEND = true
    -- Both "player" and "target" fire when targeting yourself; only 1 heal crit should count!
    FireEvent("UNIT_COMBAT", "player", "HEAL", "CRITICAL", 950)
    FireEvent("UNIT_COMBAT", "target", "HEAL", "CRITICAL", 950)
    RunTimers()
    """)
    assert db2.totalHealScoops == 1, f"Self-targeted heal double-counted: {db2.totalHealScoops}"
    assert db2.totalDamageScoops == 0

    # Group heal with aggro filter: ignored without recent cast, counted right after player spellcast
    lua2.execute("""
    _G.TEST_IN_GROUP = true
    _G.TEST_TARGET_IS_SELF = false
    _G.TEST_TARGET_IS_FRIEND = true
    _G.TEST_TIME = 220.0
    FireEvent("UNIT_COMBAT", "target", "HEAL", "CRITICAL", 1100)
    RunTimers()
    """)
    assert db2.totalHealScoops == 1

    lua2.execute("""
    _G.TEST_TIME = 225.0
    FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 2061)
    _G.TEST_TIME = 225.2
    FireEvent("UNIT_COMBAT", "target", "HEAL", "CRITICAL", 1250)
    RunTimers()
    """)
    assert db2.totalHealScoops == 2
    assert db2.recordHeal == 1250

    # Disabling trackHeal ignores subsequent heal crits
    db2.trackHeal = False
    lua2.execute("""
    _G.TEST_TIME = 226.0
    FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", 2061)
    FireEvent("UNIT_COMBAT", "player", "HEAL", "CRITICAL", 1500)
    RunTimers()
    """)
    assert db2.totalHealScoops == 2

    # /scoop test heal runs cleanly
    lua2.globals().SlashCmdList["SCOOPIFY"]("test heal")
    print("PASS: test_heal_and_damage_split")


if __name__ == "__main__":
    test_toc_files_exist()
    test_counters_and_resets()
    test_sounds_modes_and_custom()
    test_cleu_and_group_filter()
    test_heal_and_damage_split()
    test_ui_options_and_slash()
    print("ALL SCOOPIFY TESTS PASSED!")
