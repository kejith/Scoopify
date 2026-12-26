# /// script
# requires-python = ">=3.11"
# dependencies = ["lupa>=2.0"]
# ///
"""Tests for Scoopify without the game: runs the addon in Lua 5.4 against a stubbed WoW API.

    uv run tests/test_addon.py
"""

import os
import re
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


def toc_version():
    return next(line.split(":", 1)[1].strip() for line in read_file("Scoopify.toc").splitlines() if line.startswith("## Version:"))


def new_runtime(locale="deDE", pre_db_lua=None, cleu_restricted=True):
    """The stubbed game, before the addon is loaded."""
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
    _G.TEST_TARGET_ATTACKABLE = true
    _G.TEST_TARGET_EXISTS = true
    _G.TEST_CLEU_RESTRICTED = true
    _G.TEST_CLEU_EVENT = nil
    _G.TEST_FRAMES = {}
    _G.TEST_EVENT_FRAMES = {}
    _G.TEST_TOOLTIP_LINES = {}
    _G.TEST_TOOLTIP_OWNER = nil
    _G.TEST_TOOLTIP_ANCHOR = nil
    _G.TEST_UNIT_NAMES = {}
    _G.TEST_SPELLS = {}
    _G.TEST_ATTACK_SPEED = { 2.4, nil, 1.8 }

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
    function UnitName(u)
        if u and u ~= "player" and _G.TEST_UNIT_NAMES[u] then
            return _G.TEST_UNIT_NAMES[u]
        end
        return _G.TEST_CHAR_NAME
    end
    function UnitAttackSpeed()
        return _G.TEST_ATTACK_SPEED[1], _G.TEST_ATTACK_SPEED[2], _G.TEST_ATTACK_SPEED[3]
    end
    C_Spell = {
        GetSpellName = function(id)
            local s = _G.TEST_SPELLS[id]
            return s and s.name or nil
        end,
        IsSpellHarmful = function(id)
            local s = _G.TEST_SPELLS[id]
            if s then return s.harmful end
            return nil
        end,
        IsSpellHelpful = function(id)
            local s = _G.TEST_SPELLS[id]
            if s then return s.helpful end
            return nil
        end,
        GetSpellDescription = function(id)
            local s = _G.TEST_SPELLS[id]
            return s and s.desc or nil
        end,
    }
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
    function UnitCanAttack() return _G.TEST_TARGET_ATTACKABLE == true end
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
            _mouseOver = false,
            _top = 400,
            _bottom = 600,
        }
        function w:SetSize(x, y) self._width = x; self._height = y end
        function w:SetWidth(x) self._width = x end
        function w:SetHeight(y) self._height = y end
        function w:GetHeight() return self._height end
        function w:GetWidth() return self._width end
        function w:GetTop() return self._top end
        function w:GetBottom() return self._bottom end
        function w:IsMouseOver() return self._mouseOver == true end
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
        function w:SetVertexColor(...) self._vertexColor = { ... } end
        function w:SetBlendMode(...) end
        function w:SetNormalAtlas(a) self._normalAtlas = a end
        function w:SetPushedAtlas(a) self._pushedAtlas = a end
        function w:SetHighlightAtlas(a) self._highlightAtlas = a end
        function w:SetNormalTexture(t)
            self._normalTex = t
            self._normalTexObj = MakeWidget("Texture", nil, self)
            self._normalTexObj._texture = t
        end
        function w:GetNormalTexture() return self._normalTexObj end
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
        function w:SetTextColor(...) self._textColor = { ... } end
        function w:SetJustifyH(...) end
        function w:SetWordWrap(...) end
        function w:GetStringWidth()
            local plain = self._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            return #plain * 6
        end
        function w:SetColorTexture(...) self._color = { ... } end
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
    UIParent._top = 1080
    UIParent._height = 1080
    function CreateFrame(wtype, name, parent, template)
        return MakeWidget(wtype, name, parent, template)
    end

    GameTooltip = {
        SetOwner = function(_, owner, anchor)
            _G.TEST_TOOLTIP_OWNER = owner
            _G.TEST_TOOLTIP_ANCHOR = anchor
        end,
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
    if cleu_restricted:
        # Forever, seen in the game: the function that reads the combat log does not exist there.
        lua.execute("C_CombatLog.GetCurrentEventInfo = nil")
    lua.globals().TEST_VERSION = toc_version()
    lua.execute('C_AddOns = { GetAddOnMetadata = function(_, key) return key == "Version" and TEST_VERSION or nil end }')

    if pre_db_lua:
        lua.execute(pre_db_lua)
    return lua


def load_addon(lua):
    """Runs the files of the .toc like the client does, in order, sharing one table, and logs in."""
    ns = lua.table()
    for fname in toc_lua_files():
        src = read_file(fname)
        chunk = lua.eval(f"function(...) {src}\nend")
        chunk("Scoopify", ns)

    lua.execute('FireEvent("ADDON_LOADED", "Scoopify")')
    lua.execute('FireEvent("PLAYER_LOGIN")')
    return ns


def make_env(locale="deDE", pre_db_lua=None, cleu_restricted=True):
    lua = new_runtime(locale, pre_db_lua, cleu_restricted)
    return lua, load_addon(lua)


def test_toc_files_exist():
    files = toc_lua_files()
    assert files == ["Locales.lua", "Sounds.lua", "Scoopify.lua", "UI.lua", "Options.lua"]
    for f in files:
        assert os.path.isfile(os.path.join(ROOT, f)), f"Missing TOC file: {f}"
    assert os.path.isfile(os.path.join(ROOT, "sounds", "crit.mp3")), "Missing sounds/crit.mp3"
    assert os.path.isfile(os.path.join(ROOT, "Media", "Icon.tga")), "Missing Media/Icon.tga"
    print("PASS: test_toc_files_exist")


def test_locale_keys_are_used():
    """Every text is read as L.KEY somewhere, every L.KEY has a text, and no translation is left over."""
    code = "\n".join(read_file(f) for f in toc_lua_files() if f != "Locales.lua")
    code = re.sub(r"--[^\n]*", "", code)
    assert not re.search(r"\bL\[|\bns\.L\b(?!\s*\n)", code), "a text is looked up another way, which this test cannot follow"
    used = set(re.findall(r"\bL\.([A-Z][A-Z0-9_]*)\b", code))
    english, german = read_file("Locales.lua").split("local de = {")
    keys = set(re.findall(r"^    ([A-Z][A-Z0-9_]*) = ", english, re.M))
    translated = set(re.findall(r"^        ([A-Z][A-Z0-9_]*) = ", german, re.M))
    assert len(keys) > 100 and len(translated) > 100, "the format of Locales.lua changed"
    assert keys <= used, f"unused texts: {sorted(keys - used)}"
    assert used <= keys, f"missing texts: {sorted(used - keys)}"
    assert translated <= keys, f"translations without an English text: {sorted(translated - keys)}"
    print("PASS: test_locale_keys_are_used")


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
            channel = "SFX",
        }
        """,
    )
    db = lua.globals().ScoopifyDB
    assert db.totalScoops == 250
    assert db.totalDamageScoops == 250
    assert db.totalHealScoops == 0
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
    assert ns.sessionScoops == 2

    # Reset current counter only: keeps both character total and account total!
    ns.ResetCurrent(ns)
    assert db.characters["Alpha-Everlook"].currentScoops == 0
    assert ns.sessionScoops == 0
    assert db.characters["Alpha-Everlook"].scoops == 2, "Char total must survive current reset"
    assert db.totalScoops == 252, "Account total must survive current reset"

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
    assert db.totalScoops == 254
    assert db.characters["Alpha-Everlook"].scoops == 3

    # Reset all keeps per-character sound preference
    db.characters["Alpha-Everlook"].soundId = "wow_coin"
    ns.ResetAll(ns)
    assert db.totalScoops == 0
    assert db.characters["Alpha-Everlook"].scoops == 0
    assert db.characters["Alpha-Everlook"].soundId == "wow_coin"
    print("PASS: test_counters_and_resets")


def test_leftover_pvp_only_setting():
    # Up to 1.7.1 the saved settings had a pvpOnly that nothing could switch on. Whatever is in there, crits sound.
    for value in ("false", "true"):
        lua, _ = make_env(pre_db_lua=f"""
            ScoopifyDB = {{ schemaVersion = 4, pvpOnly = {value}, muteInRaid = true, totalScoops = 7, totalDamageScoops = 7 }}
            IsInInstance = function() return INST_TYPE ~= "none", INST_TYPE end""")
        g = lua.globals()
        for n, (place, sounds) in enumerate({"none": 1, "party": 2, "pvp": 3, "raid": 3}.items()):
            lua.execute(f"""INST_TYPE, TEST_TIME = "{place}", {200 + n}
                FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 100)
                RunTimers()""")
            assert len(g.TEST_PLAYED) == sounds, (value, place)
        assert g.ScoopifyDB.totalDamageScoops == 11 and g.ScoopifyDB.muteInRaid is True
    lua, _ = make_env()
    assert lua.globals().ScoopifyDB.pvpOnly is None
    print("PASS: test_leftover_pvp_only_setting")


def test_sounds_modes_and_custom():
    lua, ns = make_env(locale="enUS")
    db = lua.globals().ScoopifyDB
    played = lua.globals().TEST_PLAYED

    # Single mode default -> sounds/crit.mp3
    lua.execute('_G.TEST_TIME = 105.0; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 500)')
    lua.execute("RunTimers()")
    assert played[1].kind == "file" and played[1].path.endswith("Scoopify\\sounds\\crit.mp3")

    # Per-character sound mode
    db.soundMode = "per_char"
    db.characters["Alpha-Everlook"].soundId = "wow_ready"
    lua.execute('_G.TEST_TIME = 107.0; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 400)')
    lua.execute("RunTimers()")
    assert played[2].kind == "kit" and played[2].kit == 8960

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


def test_crits_taken_by_a_friendly_target():
    lua, _ = make_env(locale="enUS")
    db = lua.globals().ScoopifyDB
    # Yourself or a friend targeted, a mob crits them: not your crit, with any group filter.
    lua.execute("_G.TEST_TARGET_ATTACKABLE = false")
    for i, (group, mode) in enumerate([(False, "smart"), (True, "always"), (True, "aggro")]):
        lua.globals().TEST_IN_GROUP = group
        db.groupFilter = mode
        lua.execute(f'_G.TEST_TIME = {200 + i * 5}; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 300); RunTimers()')
    assert db.totalScoops == 0 and len(lua.globals().TEST_PLAYED) == 0
    lua.execute('_G.TEST_TARGET_ATTACKABLE = true; _G.TEST_IN_GROUP = false; _G.TEST_TIME = 230; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 300); RunTimers()')
    assert db.totalScoops == 1
    # The killing blow: the dead target can no longer be attacked.
    lua.execute('function UnitIsDead() return true end; _G.TEST_TARGET_ATTACKABLE = false; _G.TEST_TIME = 240; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 300); RunTimers()')
    assert db.totalScoops == 2
    print("PASS: test_crits_taken_by_a_friendly_target")


def test_crit_sound_does_not_walk_libsharedmedia():
    lua, ns = make_env(locale="enUS", pre_db_lua="""
        _G.TEST_LSM_FETCHES, _G.TEST_LSM_LISTS = 0, 0
        local lsm = {}
        function lsm:List() _G.TEST_LSM_LISTS = _G.TEST_LSM_LISTS + 1; return { "Horn", "Gong" } end
        function lsm:Fetch(_, name)
            _G.TEST_LSM_FETCHES = _G.TEST_LSM_FETCHES + 1
            return (name == "Horn" or name == "Gong") and ("Interface/Sounds/" .. name .. ".ogg") or nil
        end
        function LibStub(major) if major == "LibSharedMedia-3.0" then return lsm end end
    """)
    g = lua.globals()
    db = g.ScoopifyDB

    def crit(at):
        g.TEST_LSM_FETCHES, g.TEST_LSM_LISTS = 0, 0
        lua.execute(f'_G.TEST_TIME = {at}; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 5); RunTimers()')
        return g.TEST_PLAYED[len(g.TEST_PLAYED)]

    assert crit(300).path.endswith("crit.mp3") and g.TEST_LSM_LISTS == 0 and g.TEST_LSM_FETCHES == 0
    db.soundMode = "random"
    crit(305)
    assert g.TEST_LSM_LISTS == 0 and g.TEST_LSM_FETCHES == 0
    db.soundMode, db.soundId = "single", "lsm:Horn"
    assert crit(310).path.endswith("Horn.ogg") and g.TEST_LSM_LISTS == 0 and g.TEST_LSM_FETCHES == 1
    # A sound whose addon is gone falls back to the classic one.
    db.soundId = "lsm:Gone"
    assert crit(315).path.endswith("crit.mp3")
    assert ns.Sounds.GetById(ns.Sounds, "nothing") is None
    print("PASS: test_crit_sound_does_not_walk_libsharedmedia")


def test_unplayable_sound_is_reported():
    lua, ns = make_env(locale="enUS")

    def said(part):
        return [line for line in lua.globals().TEST_LOGS.values() if part in line]

    lua.execute('SlashCmdList["SCOOPIFY"]("addsound here.mp3 Here")')
    assert len(lua.globals().TEST_PLAYED) == 1 and lua.globals().TEST_PLAYED[1].path.endswith("here.mp3")
    assert not said("Could not play")
    # A sound that cannot play: nil instead of true.
    lua.execute("function PlaySoundFile() return nil end; function PlaySound() return nil end")
    lua.execute('SlashCmdList["SCOOPIFY"]("addsound late.mp3 Late")')
    assert len(said("Could not play sound 'Late'")) == 1
    lua.execute('SlashCmdList["SCOOPIFY"]("addsound 4711 Kit")')
    assert len(said("Could not play sound 'Kit'")) == 1
    # A crit stays quiet about it.
    before = len(said("Could not play"))
    lua.execute('_G.TEST_TIME = 400; FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 5); RunTimers()')
    assert len(said("Could not play")) == before
    print("PASS: test_unplayable_sound_is_reported")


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
        {"showCurrent": True, "showDamage": True, "showHeal": True, "showCharTotal": True, "showAccountTotal": True},
        {"showCurrent": True, "showDamage": False, "showHeal": False, "showCharTotal": True, "showAccountTotal": True},
        {"showCurrent": False, "showDamage": False, "showHeal": False, "showCharTotal": False, "showAccountTotal": False},
    ):
        for k, v in cfg.items():
            db[k] = v
        for w in (170, 224, 340):
            ns.UI.frame.SetWidth(ns.UI.frame, w)
            ns.UI.Layout(ns.UI)
        ns.UI.Update(ns.UI)

    # Restore compact defaults & verify single-line Total / DMG / HEAL + auto-hide menu
    db.showCurrent = True
    db.showDamage = True
    db.showHeal = True
    db.showCharTotal = False
    db.showAccountTotal = False
    db.autoHideMenu = True
    db.lockUI = False
    ns.UI.Update(ns.UI)
    assert ns.UI.totalText.IsShown(ns.UI.totalText) is True
    assert ns.UI.dmgText.IsShown(ns.UI.dmgText) is True
    assert ns.UI.healText.IsShown(ns.UI.healText) is True
    assert ns.UI.footerLine.IsShown(ns.UI.footerLine) is False
    assert ns.UI.footerLeft.IsShown(ns.UI.footerLeft) is False
    assert ns.UI.footerRight.IsShown(ns.UI.footerRight) is False
    assert ns.UI.frame.GetHeight(ns.UI.frame) == 28
    assert ns.UI.menuBar.IsShown(ns.UI.menuBar) is False
    assert ns.UI.resizeButton.IsShown(ns.UI.resizeButton) is False

    # Hovering reveals the menu bar, resize grip, and full tooltip
    lua.execute("ScoopifyCounterFrame._mouseOver = true; ScoopifyCounterFrame._scripts.OnEnter(ScoopifyCounterFrame)")
    assert ns.UI.menuBar.IsShown(ns.UI.menuBar) is True
    assert ns.UI.resizeButton.IsShown(ns.UI.resizeButton) is True
    assert len(lua.globals().TEST_TOOLTIP_LINES) >= 8

    # Moving from main frame onto menu bar / buttons keeps menu visible across timers
    lua.execute("""
    ScoopifyCounterFrame._mouseOver = false
    ScoopifyCounterFrame._scripts.OnLeave(ScoopifyCounterFrame)
    ScoopifyMenuBar._mouseOver = true
    ScoopifyMenuBar._scripts.OnEnter(ScoopifyMenuBar)
    RunTimers()
    """)
    assert ns.UI.menuBar.IsShown(ns.UI.menuBar) is True

    # Interactive horizontal resize saves width and hides grip when locked
    ns.UI.resizeButton._scripts["OnMouseDown"](ns.UI.resizeButton, "LeftButton")
    ns.UI.frame.SetWidth(ns.UI.frame, 280)
    ns.UI.resizeButton._scripts["OnMouseUp"](ns.UI.resizeButton)
    assert db.uiWidth == 280

    # Leaving all HUD elements auto-hides the menu bar and resize grip
    lua.execute("""
    ScoopifyMenuBar._mouseOver = false
    ScoopifyMenuBar._scripts.OnLeave(ScoopifyMenuBar)
    RunTimers()
    """)
    assert ns.UI.menuBar.IsShown(ns.UI.menuBar) is False
    assert ns.UI.resizeButton.IsShown(ns.UI.resizeButton) is False

    # Disabling autoHideMenu pins menu bar and resize grip permanently visible
    db.autoHideMenu = False
    ns.UI.Update(ns.UI)
    assert ns.UI.menuBar.IsShown(ns.UI.menuBar) is True
    assert ns.UI.resizeButton.IsShown(ns.UI.resizeButton) is True

    db.lockUI = True
    ns.UI.Update(ns.UI)
    assert ns.UI.resizeButton.IsShown(ns.UI.resizeButton) is False
    db.lockUI = False
    db.autoHideMenu = True
    ns.UI.Update(ns.UI)

    # Header buttons: toggle active, settings open, close, and reset current
    lua.execute("ScoopifyCounterFrame._mouseOver = true; ScoopifyCounterFrame._scripts.OnEnter(ScoopifyCounterFrame)")
    assert len(lua.globals().TEST_TOOLTIP_LINES) >= 8

    ns.UI.toggleButton._scripts["OnClick"](ns.UI.toggleButton)
    assert db.active is False
    ns.UI.toggleButton._scripts["OnClick"](ns.UI.toggleButton)
    assert db.active is True
    ns.UI.Flash(ns.UI, "damage")
    ns.UI.Flash(ns.UI, "heal")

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


def test_compact_hud_and_migration():
    # 1) Schema v2 -> v3 migration switches HUD to compact 1-line + auto-hide menu
    lua, ns = make_env(
        locale="enUS",
        pre_db_lua="""
        ScoopifyDB = {
            schemaVersion = 2,
            showCharTotal = true,
            showAccountTotal = true,
            totalScoops = 720,
            totalDamageScoops = 689,
            totalHealScoops = 31,
        }
        """,
    )
    db = lua.globals().ScoopifyDB
    assert db.schemaVersion == 4
    assert db.autoHideMenu is True
    assert db.groupFilter == "smart"
    assert db.showCharTotal is False
    assert db.showAccountTotal is False
    assert ns.UI.frame.GetHeight(ns.UI.frame) == 28
    assert ns.UI.menuBar.IsShown(ns.UI.menuBar) is False
    assert ns.UI.totalText.IsShown(ns.UI.totalText) is True
    assert ns.UI.dmgText.IsShown(ns.UI.dmgText) is True
    assert ns.UI.healText.IsShown(ns.UI.healText) is True

    # Tooltip contains all minimized stats (Char total, Account total, Breakdown)
    lua.execute("ScoopifyCounterFrame._mouseOver = true; ScoopifyCounterFrame._scripts.OnEnter(ScoopifyCounterFrame)")
    tooltip_text = "\n".join(lua.globals().TEST_TOOLTIP_LINES.values())
    assert "Character Total" in tooltip_text
    assert "Account Total" in tooltip_text

    # Near top edge of screen: menu flips below main frame instead of clipping offscreen
    lua.execute("ScoopifyCounterFrame._top = 1075; ScoopifyCounterFrame._scripts.OnEnter(ScoopifyCounterFrame)")
    assert ns.UI.menuBar._point[1] == "TOPRIGHT"
    assert ns.UI.menuBar._point[3] == "BOTTOMRIGHT"

    # Lower half of screen: tooltip anchors ABOVE menuBar so it never covers the HUD
    lua.execute("ScoopifyCounterFrame._top = 300; ScoopifyCounterFrame._bottom = 260; ScoopifyCounterFrame._scripts.OnEnter(ScoopifyCounterFrame)")
    assert lua.globals().TEST_TOOLTIP_ANCHOR == "ANCHOR_TOP"
    assert lua.globals().TEST_TOOLTIP_OWNER._name == "ScoopifyMenuBar"

    # 2) Already-v4 DB preserves user customizations
    lua2, ns2 = make_env(
        locale="enUS",
        pre_db_lua="""
        ScoopifyDB = {
            schemaVersion = 4,
            autoHideMenu = false,
            showCharTotal = true,
            showAccountTotal = true,
            groupFilter = "aggro",
        }
        """,
    )
    db2 = lua2.globals().ScoopifyDB
    assert db2.autoHideMenu is False
    assert db2.showCharTotal is True
    assert db2.showAccountTotal is True
    assert db2.groupFilter == "aggro"
    assert ns2.UI.menuBar.IsShown(ns2.UI.menuBar) is True
    assert ns2.UI.footerLine.IsShown(ns2.UI.footerLine) is True
    print("PASS: test_compact_hud_and_migration")


# What a player of 1.7.0 may have saved: records and everything that hung on them switched on.
OLD_SAVED = """
ScoopifyDB = {
    schemaVersion = 4, showRecords = true, showStreak = true, showRecordBanner = true, recordSoundId = "wow_epicloot",
    announceChannel = "SAY", autoScreenshot = true, minDamage = 5000, spellFilterMode = "whitelist",
    recordPlayer = 1874, recordChar = "Alpha", recordHeal = 566, recordHealChar = "Alpha",
    characters = { ["Alpha-Everlook"] = { name = "Alpha", realm = "Everlook", scoops = 5, record = 1874, recordHeal = 566, bestStreak = 5,
        spellRecords = { Pyroblast = { crit = 1874, normal = 900, spellID = 11366 } } } },
}
function GetStatistic() return "2480" end
TEST_CHATS, TEST_SHOTS = 0, 0
function SendChatMessage() TEST_CHATS = TEST_CHATS + 1 end
function Screenshot() TEST_SHOTS = TEST_SHOTS + 1 end
"""


def everything_said(lua):
    """Every text of the windows, the settings, the tooltip and the chat."""
    lua.execute("""
        SlashCmdList.SCOOPIFY("")
        SlashCmdList.SCOOPIFY("stats")
        SlashCmdList.SCOOPIFY("test")
        ScoopifyCounterFrame._scripts.OnEnter(ScoopifyCounterFrame)
        TEST_TEXTS = {}
        for _, w in ipairs(TEST_FRAMES) do
            if w._shown then table.insert(TEST_TEXTS, w._text) end
        end
        for _, list in ipairs({ TEST_TOOLTIP_LINES, TEST_LOGS }) do
            for _, line in ipairs(list) do table.insert(TEST_TEXTS, line) end
        end
    """)
    return "\n".join(lua.globals().TEST_TEXTS.values())


def test_forever_offers_only_what_works():
    for locale in ("enUS", "deDE"):
        lua, ns = make_env(locale=locale, pre_db_lua=OLD_SAVED)
        db = lua.globals().ScoopifyDB
        assert ns.IsCLEUActive(ns) is False
        for n in range(12):
            lua.execute(f"""
                TEST_TIME = {200 + n}
                FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", {{ __secret = true }})
                FireEvent("CRITERIA_UPDATE")
                FireEvent("PLAYER_REGEN_ENABLED")
                RunTimers()
            """)
        assert db.totalDamageScoops == 12, "a saved filter without effect must not stop the counter"
        said = everything_said(lua)
        texts = [ns.L[k] for k in ("TT_STREAK", "HUD_STREAK_LABEL", "OPT_SHOW_STREAK", "OPT_STREAK_BANNER", "BTN_TEST_BANNER", "TT_CRIT_RATE",
                                   "OPT_MIN_DMG", "OPT_MIN_HEAL", "OPT_TRACK_DOTS", "OPT_TRACK_HOTS", "OPT_TRACK_AUTO", "OPT_TRACK_PETS",
                                   "OPT_IGNORE_OVERHEAL", "OPT_SPELL_FILTER_MODE", "OPT_SPELL_FILTER_ADD")]
        for text in texts + ["Record", "RECORD", "Rekord", "REKORD", "1.874", "1,874", "2.480", "2,480"]:
            assert text not in said, f"{locale}: {text!r} is offered or shown without the combat log"
        assert ns.L.OPT_MUTE_RAID in said and ns.L.TT_ACCOUNT_TOTAL in said
        assert toc_version() in said, "the settings must name the version of the .toc"
        assert ns.UI.streakBanner is None
        assert lua.globals().TEST_CHATS == 0 and lua.globals().TEST_SHOTS == 0
        assert not any(p.kit == 31578 for p in lua.globals().TEST_PLAYED.values()), "the record sound must stay silent"
        lua.globals().SlashCmdList["SCOOPIFY"]("filter off")
        assert ns.L.FILTER_NEEDS_LOG in list(lua.globals().TEST_LOGS.values())[-1] and db.spellFilterMode == "whitelist"
        # The old records stay in the file, unused.
        assert db.recordPlayer == 1874 and db.characters["Alpha-Everlook"].spellRecords["Pyroblast"].crit == 1874
    print("PASS: test_forever_offers_only_what_works")


def test_no_records_with_combat_log():
    for locale in ("enUS", "deDE"):
        lua, ns = make_env(locale=locale, cleu_restricted=False, pre_db_lua=OLD_SAVED + 'ScoopifyDB.minDamage, ScoopifyDB.spellFilterMode = 0, "off"')
        lua.execute("""
            TEST_TIME = 200.0
            TEST_CLEU_EVENT = { 0, "SPELL_DAMAGE", false, "Player-1234-00000001", "Alpha", 0x511, 0, "Creature-1", "Ragnaros", 0, 0, 11366, "Pyroblast", 4, 4200, 0, 4, 0, 0, 0, true }
            FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
            FireEvent("PLAYER_REGEN_ENABLED")
            RunTimers()
        """)
        said = everything_said(lua)
        assert "Record" not in said and "Rekord" not in said and "REKORD" not in said
        assert ns.L.TT_CRIT_RATE in said and ns.L.OPT_SHOW_STREAK in said and ns.L.OPT_MIN_DMG in said
        assert lua.globals().TEST_CHATS == 0 and lua.globals().TEST_SHOTS == 0
    # Whoever had switched the banner off keeps it off.
    lua, _ = make_env(pre_db_lua="ScoopifyDB = { schemaVersion = 4, showRecordBanner = false }")
    assert lua.globals().ScoopifyDB.showStreakBanner is False
    print("PASS: test_no_records_with_combat_log")


def test_smart_group_attribution():
    # Scenario 1: Elemental/Resto Shaman in a 5-man dungeon (Tank has aggro, NOT the player!)
    lua, ns = make_env(locale="deDE", cleu_restricted=True)
    db = lua.globals().ScoopifyDB
    assert db.groupFilter == "smart"

    lua.execute("""
    _G.TEST_CHAR_CLASS = "SHAMAN"
    _G.TEST_IN_GROUP = true
    _G.TEST_TARGET_IS_PLAYER = false
    _G.TEST_TARGET_EXISTS = true
    _G.TEST_UNIT_NAMES = { party1 = "Tanky", party2 = "Magey" }
    _G.TEST_SPELLS = {
        [403]  = { name = "Blitzschlag", harmful = true, helpful = false, desc = "Verursacht 420 Naturschaden." },
        [331]  = { name = "Welle der Heilung", harmful = false, helpful = true, desc = "Heilt ein freundliches Ziel um 600 Gesundheit." },
        [1064] = { name = "Kettenheilung", harmful = false, helpful = true, desc = "Heilt ein Ziel und springt auf nahe Gruppenmitglieder." },
        [15407]= { name = "Gedankenschinden", harmful = true, helpful = false, desc = "Verursacht Schattenschaden." },
        [12294]= { name = "Tödlicher Stoß", harmful = true, helpful = false, desc = "Verursacht Waffenschaden." },
    }

    -- Tank (Physical=1), Mage (Arcane=64), Warlock (Shadow=32) crit while player is idle -> 0 counted!
    _G.TEST_TIME = 400.0
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 1)
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 64)
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 32)
    RunTimers()
    """)
    assert db.totalDamageScoops == 0, f"Should ignore other players' crits: {db.totalDamageScoops}"

    # Player casts Lightning Bolt (Nature=8): Tank Physical crit is ignored, player's Nature crit counts ONCE,
    # and a second Shaman's Nature crit 0.2s later is rejected (cast slot already consumed)!
    lua.execute("""
    _G.TEST_TIME = 402.0
    FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-lb-1", 403)
    _G.TEST_TIME = 402.2
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 1)  -- tank physical -> ignore
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 8)  -- player's LB -> COUNT!
    _G.TEST_TIME = 402.4
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 8)  -- other shaman -> ignore!
    RunTimers()
    """)
    assert db.totalDamageScoops == 1, f"Expected exactly 1 Lightning Bolt crit, got {db.totalDamageScoops}"

    # Mouseover Heal on party1 ("Tanky") while boss is targeted -> counts! Other healer's crit on party2 -> ignored!
    lua.execute("""
    _G.TEST_TIME = 405.0
    FireEvent("UNIT_SPELLCAST_SENT", "player", "Tanky", "cast-hw-1", 331)
    _G.TEST_TIME = 406.5
    FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-hw-1", 331)
    _G.TEST_TIME = 406.6
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 8)  -- heal must NOT open damage window!
    FireEvent("UNIT_COMBAT", "party1", "HEAL", "CRITICAL", { __secret = true }, 8)   -- Tanky -> COUNT!
    _G.TEST_TIME = 407.1
    FireEvent("UNIT_COMBAT", "party2", "HEAL", "CRITICAL", { __secret = true }, 2)   -- Other healer on Magey -> ignore!
    RunTimers()
    """)
    assert db.totalDamageScoops == 1
    assert db.totalHealScoops == 1, f"Expected 1 mouseover heal crit on Tanky, got {db.totalHealScoops}"

    # Chain Heal (multi-target) hits both party1 and party2 -> both count!
    lua.execute("""
    _G.TEST_TIME = 410.0
    FireEvent("UNIT_SPELLCAST_SENT", "player", "Tanky", "cast-ch-1", 1064)
    _G.TEST_TIME = 412.0
    FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-ch-1", 1064)
    _G.TEST_TIME = 412.1
    FireEvent("UNIT_COMBAT", "party1", "HEAL", "CRITICAL", { __secret = true }, 8)
    FireEvent("UNIT_COMBAT", "party2", "HEAL", "CRITICAL", { __secret = true }, 8)
    RunTimers()
    """)
    assert db.totalHealScoops == 3, f"Expected 3 total heal crits after Chain Heal, got {db.totalHealScoops}"

    # Scenario 2: Melee DPS (Warrior) with auto-attack active -> Physical auto-attacks paced by weapon speed,
    # spell crits rejected, Mortal Strike opens immediate Physical slot!
    lua.execute("""
    _G.TEST_CHAR_CLASS = "WARRIOR"
    _G.TEST_ATTACK_SPEED = { 3.0, nil, nil }
    FireEvent("PLAYER_ENTER_COMBAT")
    _G.TEST_TIME = 420.0
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 4)  -- Mage Fire -> ignore!
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 1)  -- 1st auto-attack -> COUNT!
    _G.TEST_TIME = 420.2
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 1)  -- Rogue auto 0.2s later -> paced/ignored!
    _G.TEST_TIME = 420.5
    FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-ms-1", 12294)
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 1)  -- Mortal Strike -> COUNT immediately!
    RunTimers()
    """)
    assert db.totalDamageScoops == 3, f"Expected 1 LB + 1 Auto + 1 MS = 3, got {db.totalDamageScoops}"

    # Scenario 3: Channeled Shadow spell (Mind Flay) counts multiple Shadow ticks while rejecting Fire
    lua.execute("""
    FireEvent("PLAYER_LEAVE_COMBAT")
    _G.TEST_CHAR_CLASS = "PRIEST"
    _G.TEST_TIME = 430.0
    FireEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "chan-1", 15407)
    _G.TEST_TIME = 431.0
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 32) -- Shadow tick 1 -> COUNT!
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 4)  -- Fire -> ignore!
    _G.TEST_TIME = 432.0
    FireEvent("UNIT_COMBAT", "target", "WOUND", "CRITICAL", { __secret = true }, 32) -- Shadow tick 2 -> COUNT!
    FireEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "chan-1", 15407)
    RunTimers()
    """)
    assert db.totalDamageScoops == 5, f"Expected 5 damage crits after 2 Mind Flay ticks, got {db.totalDamageScoops}"

    # /scoop debug toggles cleanly
    lua.globals().SlashCmdList["SCOOPIFY"]("debug")
    lua.globals().SlashCmdList["SCOOPIFY"]("debug")
    print("PASS: test_smart_group_attribution")


def test_color_scheme_velvet_rose():
    # Verify rose icon asset exists on disk
    assert os.path.isfile(os.path.join(ROOT, "Media", "IconRose.tga")), "Missing Media/IconRose.tga"

    lua, ns = make_env("deDE")
    db = lua.globals().ScoopifyDB
    slash = lua.globals().SlashCmdList["SCOOPIFY"]

    # Default scheme is classic; German locale exposes neutral "Farbschema" labels
    assert db.colorScheme == "classic"
    assert ns.L.OPT_COLOR_SCHEME == "Farbschema:"
    assert ns.L.SCHEME_VELVET_ROSE == "Velvet Rosé"
    assert ns.L.SCHEME_VIVID_ROSE == "Vivid Rosé"
    assert ns.UI.statusIcon._texture.endswith("\\Media\\Icon")
    assert not ns.UI.frameSheen._shown

    # Keep a custom user chat color to ensure switching schemes preserves it
    db.color = "|cff112233"
    assert ns.GetChatColor(ns, "prefix") == "|cff112233"

    # Switch to subtle Velvet Rose via slash command
    slash("theme velvet")
    assert db.colorScheme == "velvet_rose"
    assert ns.GetColorScheme(ns) == "velvet_rose"
    assert ns.UI.statusIcon._texture.endswith("\\Media\\IconRose")
    assert ns.UI.frameSheen._shown
    assert abs(ns.UI.frame._bg[1] - 0.149) < 0.01
    assert abs(ns.UI.frame._border[1] - 0.902) < 0.01
    assert "|cffF5C2D1" in ns.UI.totalText._text
    assert "|cffF47CA8" in ns.UI.dmgText._text
    assert "|cff9EE6C8" in ns.UI.healText._text
    assert ns.GetChatColor(ns, "prefix") == "|cffF49AC1"
    assert ns.GetChatColor(ns, "heal") == "|cff9EE6C8"
    assert db.color == "|cff112233"

    # Switch to Vivid Rose via bare /scoop theme cycle (velvet_rose -> vivid_rose)
    slash("theme")
    assert db.colorScheme == "vivid_rose"
    assert ns.GetColorScheme(ns) == "vivid_rose"
    assert ns.UI.statusIcon._texture.endswith("\\Media\\IconRose")
    assert ns.UI.frameSheen._shown
    assert abs(ns.UI.frame._bg[1] - 0.361) < 0.01
    assert abs(ns.UI.frame._border[1] - 1.0) < 0.01
    assert abs(ns.UI.frame._border[3] - 0.659) < 0.01
    assert "|cffFFE2B8" in ns.UI.totalText._text
    assert "|cffFF77BD" in ns.UI.dmgText._text
    assert "|cff72F5C8" in ns.UI.healText._text
    assert ns.GetChatColor(ns, "prefix") == "|cffFF6BB8"
    assert ns.GetChatColor(ns, "heal") == "|cff72f5c8"
    assert db.color == "|cff112233"

    # Crit flash uses Vivid Rose accents
    ns.UI.Flash(ns.UI, "damage")
    assert ns.UI.flashOverlay._shown
    assert abs(ns.UI.flashOverlay._color[1] - 1.0) < 0.01
    assert abs(ns.UI.flashOverlay._color[3] - 0.651) < 0.01

    # Cycle back to classic via bare /scoop theme (vivid_rose -> classic)
    slash("theme")
    assert db.colorScheme == "classic"
    assert ns.UI.statusIcon._texture.endswith("\\Media\\Icon")
    assert not ns.UI.frameSheen._shown
    assert ns.GetChatColor(ns, "prefix") == "|cff112233"

    # Unknown stored value normalizes safely to classic
    db.colorScheme = "invalid_scheme"
    ns.EnsureDB(ns)
    assert db.colorScheme == "classic"
    print("PASS: test_color_scheme_velvet_rose")


def test_p0_p1_features_and_bugfixes():
    lua, ns = make_env(
        locale="enUS",
        cleu_restricted=False,
        pre_db_lua="""
        ScoopifyDB = { schemaVersion = 4 }
        _G.IN_COMBAT = false
        UnitAffectingCombat = function() return _G.IN_COMBAT end
        _G.INST_TYPE = "none"
        IsInInstance = function() return _G.INST_TYPE ~= "none", _G.INST_TYPE end
        """,
    )
    db = lua.globals().ScoopifyDB
    slash = lua.globals().SlashCmdList["SCOOPIFY"]

    c, _ = ns.GetCharData(ns)

    # Streak and crit rate
    lua.execute("""
      _G.TEST_TIME = 200.0
      _G.TEST_CLEU_EVENT = { 0, "SPELL_DAMAGE", false, "Player-1234-00000001", "Alpha", 0x511, 0, "Creature-1", "Ragnaros", 0, 0, 11366, "Pyroblast", 4, 4200, 0, 4, 0, 0, 0, true }
      FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
      _G.TEST_TIME = 202.0
      _G.TEST_CLEU_EVENT = { 0, "SPELL_DAMAGE", false, "Player-1234-00000001", "Alpha", 0x511, 0, "Creature-1", "Ragnaros", 0, 0, 11366, "Pyroblast", 4, 2100, 0, 4, 0, 0, 0, false }
      FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
      RunTimers()
    """)
    assert c.bestStreak == 1 and ns.currentStreak == 0
    assert ns.sessionHits == 2 and ns.sessionCrits == 1
    assert ns.UI.streakBanner is None
    for n in range(3):
        lua.execute(f"""
          _G.TEST_TIME = {203 + n}
          _G.TEST_CLEU_EVENT = {{ 0, "SPELL_DAMAGE", false, "Player-1234-00000001", "Alpha", 0x511, 0, "Creature-1", "Ragnaros", 0, 0, 11366, "Pyroblast", 4, 4200, 0, 4, 0, 0, 0, true }}
          FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
          RunTimers()
        """)
    assert ns.UI.streakBanner._shown and "3x" in ns.UI.streakBanner.title._text
    assert c.bestStreak == 3 and c.scoops == 4

    # DoT / Overheal / Spell Blacklist / Pet Crit filters
    lua.execute("""
      ScoopifyDB.trackDots = false
      _G.TEST_TIME = 210.0
      _G.TEST_CLEU_EVENT = { 0, "SPELL_PERIODIC_DAMAGE", false, "Player-1234-00000001", "Alpha", 0x511, 0, "Creature-1", "Mob", 0, 0, 172, "Corruption", 32, 900, 0, 32, 0, 0, 0, true }
      FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
      ScoopifyDB.ignoreOverheal = true
      _G.TEST_CLEU_EVENT = { 0, "SPELL_HEAL", false, "Player-1234-00000001", "Alpha", 0x511, 0, "Player-1234-00000001", "Alpha", 0, 0, 2061, "Flash Heal", 2, 1500, 1500, 0, true }
      FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
      RunTimers()
    """)
    assert c.scoops == 4, "DoT & 100% overheal crits must be filtered out"

    # Pet crit tracking when enabled
    lua.execute("""
      ScoopifyDB.trackPets = true
      _G.TEST_TIME = 215.0
      _G.TEST_CLEU_EVENT = { 0, "SPELL_DAMAGE", false, "Pet-1", "Wolf", 0x1111, 0, "Creature-1", "Mob", 0, 0, 17253, "Bite", 1, 650, 0, 1, 0, 0, 0, true }
      FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
      RunTimers()
    """)
    assert c.scoops == 5, c.scoops

    # Configurable throttle & context auto-mute (muteInRaid)
    slash("throttle 2.5")
    assert db.soundThrottle == 2.5
    slash("chance 50")
    assert db.soundChance == 50

    # Addon compartment toggle works
    before = db.showUI
    lua.globals().Scoopify_OnAddonCompartmentClick(None, "LeftButton")
    assert db.showUI != before

    # Lua 5.1 syntax / upvalue validation across all Scoopify Lua files
    from lupa.lua51 import LuaRuntime as Lua51Runtime
    lua51 = Lua51Runtime()
    addon_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    for fname in ("Locales.lua", "Sounds.lua", "Scoopify.lua", "UI.lua", "Options.lua"):
        with open(os.path.join(addon_root, fname), "r", encoding="utf-8") as fh:
            lua51.eval("function(...) " + fh.read() + " end")

    print("PASS: test_p0_p1_features_and_bugfixes")


if __name__ == "__main__":
    test_toc_files_exist()
    test_locale_keys_are_used()
    test_counters_and_resets()
    test_leftover_pvp_only_setting()
    test_sounds_modes_and_custom()
    test_crits_taken_by_a_friendly_target()
    test_crit_sound_does_not_walk_libsharedmedia()
    test_unplayable_sound_is_reported()
    test_cleu_and_group_filter()
    test_heal_and_damage_split()
    test_ui_options_and_slash()
    test_compact_hud_and_migration()
    test_forever_offers_only_what_works()
    test_no_records_with_combat_log()
    test_smart_group_attribution()
    test_color_scheme_velvet_rose()
    test_p0_p1_features_and_bugfixes()
    print("ALL SCOOPIFY TESTS PASSED!")
