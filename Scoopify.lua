local addonName, ns = ...
local L = ns.L

ns.VERSION = "1.2.0"
ns.sessionScoops = 0

local SOUND_THROTTLE = 0.1
local BATCH_INTERVAL = 0.3

local DEFAULTS = {
    schemaVersion = 1,
    active = true,
    chat = true,
    showUI = true,
    lockUI = false,
    minimized = false,
    displayMode = "all", -- "all", "current", "both", "char", "total"
    color = "|cff00CCFF",
    uiPoint = "CENTER",
    uiRelativePoint = "CENTER",
    uiX = 0,
    uiY = 150,
    channel = "Master", -- "Master", "SFX", "Dialog"
    soundMode = "single", -- "single", "random", "per_char"
    soundId = "scoops_classic",
    recordSoundId = "none",
    groupFilter = "aggro", -- "aggro", "always"
    totalScoops = 0,
    recordPlayer = 0,
    recordChar = "",
    soundPool = {
        scoops_classic = true,
        wow_coin = true,
        wow_ready = true,
    },
    customSounds = {},
    characters = {},
}

local lastSoundTime = 0
local batchTimer = nil
local playerGUID = nil
local cleuRegistered = false

local critBatch = {
    count = 0,
    sum = 0,
    charRecord = false,
    globalRecord = false,
}

local function CopyValue(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for k, v in pairs(value) do
        copy[k] = CopyValue(v)
    end
    return copy
end

function ns:HexToRGB(hex)
    if type(hex) ~= "string" or #hex < 10 then return 0, 0.8, 1 end
    local r = tonumber(hex:sub(5, 6), 16) or 0
    local g = tonumber(hex:sub(7, 8), 16) or 204
    local b = tonumber(hex:sub(9, 10), 16) or 255
    return r / 255, g / 255, b / 255
end

function ns:RGBToHex(r, g, b)
    r = math.min(1, math.max(0, r or 0))
    g = math.min(1, math.max(0, g or 0))
    b = math.min(1, math.max(0, b or 0))
    return string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

function ns:FormatNumber(num)
    num = tonumber(num) or 0
    local formatted = tostring(math.floor(num + 0.5))
    local sep = (GetLocale and GetLocale() == "deDE") and "." or ","
    while true do
        local nextVal, k = formatted:gsub("^(-?%d+)(%d%d%d)", "%1" .. sep .. "%2")
        formatted = nextVal
        if k == 0 then break end
    end
    return formatted
end

function ns:Print(msg)
    local color = (ScoopifyDB and ScoopifyDB.color) or DEFAULTS.color
    print(color .. "[Scoopify]|r " .. tostring(msg))
end

local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end

local function ReadValue(value)
    if IsSecret(value) then return nil end
    return value
end

local function ReadNumber(value)
    if IsSecret(value) then return nil end
    return tonumber(value)
end

local function GetCLEUInfoFunc()
    if C_CombatLog and type(C_CombatLog.GetCurrentEventInfo) == "function" then
        return C_CombatLog.GetCurrentEventInfo
    end
    if type(_G.CombatLogGetCurrentEventInfo) == "function" then
        return _G.CombatLogGetCurrentEventInfo
    end
    return nil
end

function ns:IsCLEUActive()
    if not cleuRegistered then return false end
    if not GetCLEUInfoFunc() then return false end
    if C_CombatLog and type(C_CombatLog.IsCombatLogRestricted) == "function" then
        if C_CombatLog.IsCombatLogRestricted() then
            return false
        end
    end
    return true
end

function ns:GetDetectionLabel()
    return self:IsCLEUActive() and L.DETECT_CLEU or L.DETECT_UNIT_COMBAT
end

function ns:EnsureDB()
    if type(ScoopifyDB) ~= "table" then
        ScoopifyDB = CopyValue(DEFAULTS)
        return
    end

    for key, value in pairs(DEFAULTS) do
        if ScoopifyDB[key] == nil then
            ScoopifyDB[key] = CopyValue(value)
        end
    end

    if type(ScoopifyDB.soundPool) ~= "table" then
        ScoopifyDB.soundPool = CopyValue(DEFAULTS.soundPool)
    end
    if type(ScoopifyDB.customSounds) ~= "table" then
        ScoopifyDB.customSounds = {}
    end
    if type(ScoopifyDB.characters) ~= "table" then
        ScoopifyDB.characters = {}
    end
    ScoopifyDB.totalScoops = tonumber(ScoopifyDB.totalScoops) or 0
    ScoopifyDB.recordPlayer = tonumber(ScoopifyDB.recordPlayer) or 0
    ScoopifyDB.schemaVersion = 1
end

function ns:GetCharKey()
    local name, realm
    if UnitFullName then
        name, realm = UnitFullName("player")
    end
    if (not name or name == "") and UnitName then
        name = UnitName("player")
    end
    if (not realm or realm == "") and GetNormalizedRealmName then
        realm = GetNormalizedRealmName()
    end
    if (not realm or realm == "") and GetRealmName then
        realm = GetRealmName()
    end
    name = (name and name ~= "") and name or "Unknown"
    realm = (realm and realm ~= "") and realm:gsub("%s+", "") or "Unknown"
    return name .. "-" .. realm, name, realm
end

function ns:GetCharData()
    self:EnsureDB()
    local key, name, realm = self:GetCharKey()
    local entry = ScoopifyDB.characters[key]
    if type(entry) ~= "table" then
        entry = {
            name = name,
            realm = realm,
            classFile = nil,
            currentScoops = 0,
            scoops = 0,
            record = 0,
            soundId = nil,
            lastSeen = 0,
        }
        ScoopifyDB.characters[key] = entry
    end

    entry.name = name
    entry.realm = realm
    if UnitClass then
        local _, classFile = UnitClass("player")
        if classFile then
            entry.classFile = classFile
        end
    end
    entry.currentScoops = tonumber(entry.currentScoops) or 0
    entry.scoops = tonumber(entry.scoops) or 0
    entry.record = tonumber(entry.record) or 0
    if time then
        entry.lastSeen = time()
    end
    return entry, key
end

function ns:GetSortedCharacters()
    self:EnsureDB()
    local list = {}
    for key, data in pairs(ScoopifyDB.characters) do
        if type(data) == "table" then
            list[#list + 1] = {
                key = key,
                name = data.name or key,
                realm = data.realm or "",
                classFile = data.classFile,
                scoops = tonumber(data.scoops) or 0,
                record = tonumber(data.record) or 0,
            }
        end
    end
    table.sort(list, function(a, b)
        if a.scoops ~= b.scoops then
            return a.scoops > b.scoops
        end
        return a.name < b.name
    end)
    return list
end

function ns:NotifyVisuals()
    if self.UI and self.UI.Update then
        self.UI:Update()
    end
    if self.Options and self.Options.Refresh then
        self.Options:Refresh()
    end
end

function ns:ResetCurrent()
    local charData = self:GetCharData()
    local previous = charData.currentScoops or 0
    charData.currentScoops = 0
    self.sessionScoops = 0
    self:Print(string.format(
        L.RESET_CURRENT_DONE,
        self:FormatNumber(previous),
        self:FormatNumber(charData.scoops),
        self:FormatNumber(ScoopifyDB.totalScoops)
    ))
    self:NotifyVisuals()
end

function ns:ResetCharacter()
    local charData = self:GetCharData()
    charData.currentScoops = 0
    charData.scoops = 0
    charData.record = 0
    self.sessionScoops = 0
    self:Print(string.format(L.RESET_CHAR_DONE, charData.name))
    self:NotifyVisuals()
end

function ns:ResetAll()
    self:EnsureDB()
    ScoopifyDB.totalScoops = 0
    ScoopifyDB.recordPlayer = 0
    ScoopifyDB.recordChar = ""
    self.sessionScoops = 0
    for _, charData in pairs(ScoopifyDB.characters) do
        if type(charData) == "table" then
            charData.currentScoops = 0
            charData.scoops = 0
            charData.record = 0
        end
    end
    self:Print(L.RESET_ALL_DONE)
    self:NotifyVisuals()
end

function ns:TestCrit()
    self:EnsureDB()
    local _, entry = self.Sounds:PlayForCrit(false, true)
    if self.UI and self.UI.Flash then
        self.UI:Flash(false)
    end
    local soundLabel = entry and entry.name or "?"
    self:Print(L.BTN_TEST_CRIT .. " — " .. soundLabel)
end

function ns:PrintStats()
    local charData = self:GetCharData()
    local holder = (ScoopifyDB.recordChar and ScoopifyDB.recordChar ~= "") and (" (" .. ScoopifyDB.recordChar .. ")") or ""
    self:Print(L.STATS_HEADER)
    print(string.format(
        L.STATS_CURRENT,
        self:FormatNumber(charData.currentScoops),
        self:FormatNumber(self.sessionScoops)
    ))
    print(string.format(
        L.STATS_CHAR,
        charData.name,
        self:FormatNumber(charData.scoops),
        self:FormatNumber(charData.record)
    ))
    print(string.format(
        L.STATS_TOTAL,
        self:FormatNumber(ScoopifyDB.totalScoops),
        self:FormatNumber(ScoopifyDB.recordPlayer),
        holder
    ))
end

local function FlushMessages()
    batchTimer = nil
    if critBatch.count <= 0 then return end

    local charData = ns:GetCharData()
    local count = critBatch.count
    local sum = critBatch.sum
    local isGlobalRecord = critBatch.globalRecord
    local isCharRecord = critBatch.charRecord

    critBatch.count = 0
    critBatch.sum = 0
    critBatch.charRecord = false
    critBatch.globalRecord = false

    ScoopifyDB.totalScoops = (ScoopifyDB.totalScoops or 0) + count
    charData.scoops = (charData.scoops or 0) + count
    charData.currentScoops = (charData.currentScoops or 0) + count
    ns.sessionScoops = (ns.sessionScoops or 0) + count

    if ns.UI and ns.UI.Update then
        ns.UI:Update()
    end
    if ns.UI and ns.UI.Flash then
        ns.UI:Flash(isGlobalRecord or isCharRecord)
    end
    if ns.Options and ns.Options.RefreshSummary then
        ns.Options:RefreshSummary()
    end

    if ScoopifyDB.chat then
        local color = ScoopifyDB.color or DEFAULTS.color
        local baseText = count == 1 and L.CRIT_SINGLE or string.format(L.CRIT_MULTI, count)
        local sumText = ""
        if sum > 0 then
            local formattedSum = ns:FormatNumber(sum)
            sumText = count == 1
                and string.format(L.CRIT_AMOUNT, formattedSum)
                or string.format(L.CRIT_AMOUNT_TOTAL, formattedSum)
        end
        local recordText = ""
        if isGlobalRecord then
            recordText = "|cffFFD100" .. L.NEW_GLOBAL_RECORD .. "|r" .. color
        elseif isCharRecord then
            recordText = "|cffFFD100" .. L.NEW_RECORD .. "|r" .. color
        end
        local counterText = string.format(
            L.COUNTER_SUFFIX,
            ns:FormatNumber(charData.currentScoops),
            ns:FormatNumber(charData.scoops),
            ns:FormatNumber(ScoopifyDB.totalScoops)
        )
        print(color .. baseText .. sumText .. recordText .. counterText .. "|r")
    end
end

function ns:RegisterCrit(amount)
    local charData = self:GetCharData()
    critBatch.count = critBatch.count + 1

    local isRecord = false
    if amount and amount > 0 then
        critBatch.sum = critBatch.sum + amount
        if amount > (charData.record or 0) then
            charData.record = amount
            critBatch.charRecord = true
            isRecord = true
        end
        if amount > (ScoopifyDB.recordPlayer or 0) then
            ScoopifyDB.recordPlayer = amount
            ScoopifyDB.recordChar = charData.name
            critBatch.globalRecord = true
            isRecord = true
        end
    end

    local now = GetTime and GetTime() or 0
    if (now - lastSoundTime) > SOUND_THROTTLE then
        self.Sounds:PlayForCrit(isRecord)
        lastSoundTime = now
    end

    if not batchTimer then
        if C_Timer and C_Timer.After then
            batchTimer = true
            C_Timer.After(BATCH_INTERVAL, FlushMessages)
        else
            FlushMessages()
        end
    end
end

local function HandleCLEU()
    if not ScoopifyDB or not ScoopifyDB.active then return end
    if not ns:IsCLEUActive() then return end

    local getInfo = GetCLEUInfoFunc()
    if not getInfo then return end

    local ok, _, subevent, _, sourceGUID, _, _, _, _, _, _, _, arg12, _, _, arg15, _, _, arg18, _, _, arg21 = pcall(getInfo)
    if not ok then return end

    subevent = ReadValue(subevent)
    sourceGUID = ReadValue(sourceGUID)
    if not subevent or not sourceGUID then return end

    if not playerGUID and UnitGUID then
        playerGUID = UnitGUID("player")
    end
    if not playerGUID or sourceGUID ~= playerGUID then return end

    if subevent == "SWING_DAMAGE" then
        if ReadValue(arg18) == true then
            ns:RegisterCrit(ReadNumber(arg12))
        end
    elseif subevent == "RANGE_DAMAGE" or subevent == "SPELL_DAMAGE" or subevent == "SPELL_PERIODIC_DAMAGE" then
        if ReadValue(arg21) == true then
            ns:RegisterCrit(ReadNumber(arg15))
        end
    end
end

local function HandleUnitCombat(unit, action, flag, amount)
    if not ScoopifyDB or not ScoopifyDB.active then return end
    if ns:IsCLEUActive() then return end

    flag = ReadValue(flag)
    if flag ~= "CRITICAL" then return end

    unit = ReadValue(unit)
    action = ReadValue(action)
    if unit ~= "target" or action ~= "WOUND" then return end
    if UnitAffectingCombat and not UnitAffectingCombat("player") then return end

    if ScoopifyDB.groupFilter == "always" then
        ns:RegisterCrit(ReadNumber(amount))
    else
        local inGroup = IsInGroup and IsInGroup()
        local isTargetOfTarget = UnitIsUnit and UnitIsUnit("targettarget", "player")
        local hasTargetOfTarget = UnitExists and UnitExists("targettarget")
        if not inGroup or isTargetOfTarget or not hasTargetOfTarget then
            ns:RegisterCrit(ReadNumber(amount))
        end
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("UNIT_COMBAT")

local function TryRegisterCLEU()
    if GetCLEUInfoFunc() then
        local ok = pcall(eventFrame.RegisterEvent, eventFrame, "COMBAT_LOG_EVENT_UNFILTERED")
        cleuRegistered = ok == true
    else
        cleuRegistered = false
    end
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        local loadedName = ...
        if loadedName ~= addonName then return end
        ns:EnsureDB()
        TryRegisterCLEU()
        if ns.UI and ns.UI.ApplyPosition then
            ns.UI:ApplyPosition()
        end
        if ns.Options and ns.Options.Init then
            ns.Options:Init()
        end
    elseif event == "PLAYER_LOGIN" then
        if UnitGUID then
            playerGUID = UnitGUID("player")
        end
        local charData = ns:GetCharData()
        ns:NotifyVisuals()
        ns:Print(string.format(
            L.LOADED_MSG,
            ns.VERSION,
            ns:FormatNumber(charData.scoops),
            ns:FormatNumber(ScoopifyDB.totalScoops)
        ))
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        HandleCLEU()
    elseif event == "UNIT_COMBAT" then
        HandleUnitCombat(...)
    end
end)

-- Exposed for unit testing and diagnostics
ns.FlushMessages = FlushMessages
ns.HandleCLEU = HandleCLEU
ns.HandleUnitCombat = HandleUnitCombat

SLASH_SCOOPIFY1 = "/scoopify"
SLASH_SCOOPIFY2 = "/scoop"
SlashCmdList["SCOOPIFY"] = function(rawMsg)
    ns:EnsureDB()
    local msg = (rawMsg or ""):match("^%s*(.-)%s*$")
    local cmd, rest = msg:match("^(%S+)%s*(.-)$")
    cmd = cmd and cmd:lower() or ""
    rest = rest or ""

    if cmd == "on" then
        ScoopifyDB.active = true
        ns:Print(L.ENABLED_MSG)
        ns:NotifyVisuals()
    elseif cmd == "off" then
        ScoopifyDB.active = false
        ns:Print(L.DISABLED_MSG)
        ns:NotifyVisuals()
    elseif cmd == "ui" then
        ScoopifyDB.showUI = not ScoopifyDB.showUI
        ns:Print(ScoopifyDB.showUI and L.HUD_SHOWN_MSG or L.HUD_HIDDEN_MSG)
        ns:NotifyVisuals()
    elseif cmd == "lock" then
        ScoopifyDB.lockUI = not ScoopifyDB.lockUI
        ns:Print(ScoopifyDB.lockUI and L.HUD_LOCKED_MSG or L.HUD_UNLOCKED_MSG)
        ns:NotifyVisuals()
    elseif cmd == "menu" or cmd == "config" or cmd == "options" then
        if ns.Options and ns.Options.Open then
            ns.Options:Open()
        end
    elseif cmd == "stats" then
        ns:PrintStats()
    elseif cmd == "test" then
        ns:TestCrit()
    elseif cmd == "mode" then
        local modeArg = rest:lower()
        if modeArg == "single" then
            ScoopifyDB.soundMode = "single"
        elseif modeArg == "random" then
            ScoopifyDB.soundMode = "random"
        elseif modeArg == "char" or modeArg == "per_char" then
            ScoopifyDB.soundMode = "per_char"
        else
            ns:Print("Modes: single | random | char")
            return
        end
        ns:Print(L.TT_SOUND_MODE .. ": " .. ns.Sounds:GetModeLabel(ScoopifyDB.soundMode))
        ns:NotifyVisuals()
    elseif cmd == "addsound" then
        local filePart, namePart = rest:match("^(%S+)%s*(.-)$")
        local entry, err = ns.Sounds:AddCustom(filePart, namePart)
        if not entry then
            ns:Print(err or L.CUSTOM_INVALID)
        else
            ns:Print(string.format(L.CUSTOM_ADDED, entry.name, entry.path or tostring(entry.kit)))
            ns:NotifyVisuals()
        end
    elseif cmd == "reset" then
        local target = rest:lower()
        if target == "" or target == "current" or target == "session" then
            ns:ResetCurrent()
        elseif target == "char" then
            ns:ResetCharacter()
        elseif target == "all confirm" then
            ns:ResetAll()
        elseif target == "all" then
            if StaticPopup_Show then
                StaticPopup_Show("SCOOPIFY_CONFIRM_RESET_ALL")
            else
                ns:ResetAll()
            end
        else
            ns:Print("/scoop reset [current | char | all]")
        end
    else
        ns:Print(L.HELP_HEADER)
        for _, line in ipairs(L.HELP_LINES) do
            print(line)
        end
    end
end
