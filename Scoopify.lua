local addonName, ns = ...
local L = ns.L

ns.VERSION = "1.5.0"
ns.sessionScoops = 0

local SOUND_THROTTLE = 0.1
local BATCH_INTERVAL = 0.3
local HEAL_CAST_WINDOW = 1.5

local DEFAULTS = {
    schemaVersion = 2,
    active = true,
    chat = true,
    showUI = true,
    lockUI = false,
    minimized = false,
    trackDamage = true,
    trackHeal = true,
    showCurrent = true,
    showDamageBar = true,
    showHealBar = true,
    showRecords = false,
    showCharTotal = true,
    showAccountTotal = true,
    color = "|cff00CCFF",
    uiPoint = "CENTER",
    uiRelativePoint = "CENTER",
    uiX = 0,
    uiY = 150,
    uiWidth = 240,
    channel = "Master", -- "Master", "SFX", "Dialog"
    soundMode = "single", -- "single", "random", "per_char"
    soundId = "scoops_classic",
    healSoundId = "none",
    recordSoundId = "none",
    groupFilter = "aggro", -- "aggro", "always"
    totalScoops = 0,
    totalDamageScoops = 0,
    totalHealScoops = 0,
    recordPlayer = 0,
    recordChar = "",
    recordHeal = 0,
    recordHealChar = "",
    soundPool = {
        scoops_classic = true,
        wow_coin = true,
        wow_ready = true,
    },
    customSounds = {},
    characters = {},
}

local lastSoundTime = 0
local lastPlayerSpellCastTime = -999
local batchTimer = nil
local playerGUID = nil
local cleuRegistered = false

local critBatch = {
    damageCount = 0,
    damageSum = 0,
    damageCharRecord = false,
    damageGlobalRecord = false,
    healCount = 0,
    healSum = 0,
    healCharRecord = false,
    healGlobalRecord = false,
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

    local prevSchema = tonumber(ScoopifyDB.schemaVersion) or 0
    local hadSplit = ScoopifyDB.totalDamageScoops ~= nil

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
    if not hadSplit or prevSchema < 2 then
        local existingTotal = ScoopifyDB.totalScoops
        local existingHeal = tonumber(ScoopifyDB.totalHealScoops) or 0
        if (tonumber(ScoopifyDB.totalDamageScoops) or 0) == 0 and existingTotal > 0 and existingHeal == 0 then
            ScoopifyDB.totalDamageScoops = existingTotal
        end
    end
    ScoopifyDB.totalDamageScoops = tonumber(ScoopifyDB.totalDamageScoops) or 0
    ScoopifyDB.totalHealScoops = tonumber(ScoopifyDB.totalHealScoops) or 0
    ScoopifyDB.recordPlayer = tonumber(ScoopifyDB.recordPlayer) or 0
    ScoopifyDB.recordHeal = tonumber(ScoopifyDB.recordHeal) or 0
    ScoopifyDB.schemaVersion = 2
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
            currentDamageScoops = 0,
            currentHealScoops = 0,
            scoops = 0,
            damageScoops = 0,
            healScoops = 0,
            record = 0,
            recordHeal = 0,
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
    if entry.currentDamageScoops == nil then
        entry.currentDamageScoops = entry.currentScoops
    end
    entry.currentDamageScoops = tonumber(entry.currentDamageScoops) or 0
    entry.currentHealScoops = tonumber(entry.currentHealScoops) or 0

    entry.scoops = tonumber(entry.scoops) or 0
    if entry.damageScoops == nil then
        entry.damageScoops = entry.scoops
    end
    entry.damageScoops = tonumber(entry.damageScoops) or 0
    entry.healScoops = tonumber(entry.healScoops) or 0
    entry.record = tonumber(entry.record) or 0
    entry.recordHeal = tonumber(entry.recordHeal) or 0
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
            local total = tonumber(data.scoops) or 0
            local dmg = data.damageScoops ~= nil and (tonumber(data.damageScoops) or 0) or total
            local heal = tonumber(data.healScoops) or 0
            list[#list + 1] = {
                key = key,
                name = data.name or key,
                realm = data.realm or "",
                classFile = data.classFile,
                scoops = total,
                damageScoops = dmg,
                healScoops = heal,
                record = tonumber(data.record) or 0,
                recordHeal = tonumber(data.recordHeal) or 0,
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
    charData.currentDamageScoops = 0
    charData.currentHealScoops = 0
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
    charData.currentDamageScoops = 0
    charData.currentHealScoops = 0
    charData.scoops = 0
    charData.damageScoops = 0
    charData.healScoops = 0
    charData.record = 0
    charData.recordHeal = 0
    self.sessionScoops = 0
    self:Print(string.format(L.RESET_CHAR_DONE, charData.name))
    self:NotifyVisuals()
end

function ns:ResetAll()
    self:EnsureDB()
    ScoopifyDB.totalScoops = 0
    ScoopifyDB.totalDamageScoops = 0
    ScoopifyDB.totalHealScoops = 0
    ScoopifyDB.recordPlayer = 0
    ScoopifyDB.recordChar = ""
    ScoopifyDB.recordHeal = 0
    ScoopifyDB.recordHealChar = ""
    self.sessionScoops = 0
    for _, charData in pairs(ScoopifyDB.characters) do
        if type(charData) == "table" then
            charData.currentScoops = 0
            charData.currentDamageScoops = 0
            charData.currentHealScoops = 0
            charData.scoops = 0
            charData.damageScoops = 0
            charData.healScoops = 0
            charData.record = 0
            charData.recordHeal = 0
        end
    end
    self:Print(L.RESET_ALL_DONE)
    self:NotifyVisuals()
end

function ns:TestCrit(kind)
    self:EnsureDB()
    kind = kind or "damage"
    local _, entry = self.Sounds:PlayForCrit(false, true, kind)
    if self.UI and self.UI.Flash then
        self.UI:Flash(false, kind)
    end
    local soundLabel = entry and entry.name or "?"
    self:Print(L.BTN_TEST_CRIT .. " — " .. soundLabel)
end

function ns:PrintStats()
    local charData = self:GetCharData()
    local dmgHolder = (ScoopifyDB.recordChar and ScoopifyDB.recordChar ~= "") and (" (" .. ScoopifyDB.recordChar .. ")") or ""
    local healHolder = (ScoopifyDB.recordHealChar and ScoopifyDB.recordHealChar ~= "") and (" (" .. ScoopifyDB.recordHealChar .. ")") or ""
    self:Print(L.STATS_HEADER)
    print(string.format(
        L.STATS_CURRENT,
        self:FormatNumber(charData.currentScoops),
        self:FormatNumber(charData.currentDamageScoops),
        self:FormatNumber(charData.currentHealScoops),
        self:FormatNumber(self.sessionScoops)
    ))
    print(string.format(
        L.STATS_CHAR,
        charData.name,
        self:FormatNumber(charData.scoops),
        self:FormatNumber(charData.damageScoops),
        self:FormatNumber(charData.record),
        self:FormatNumber(charData.healScoops),
        self:FormatNumber(charData.recordHeal)
    ))
    print(string.format(
        L.STATS_TOTAL,
        self:FormatNumber(ScoopifyDB.totalScoops),
        self:FormatNumber(ScoopifyDB.totalDamageScoops),
        self:FormatNumber(ScoopifyDB.recordPlayer),
        dmgHolder,
        self:FormatNumber(ScoopifyDB.totalHealScoops),
        self:FormatNumber(ScoopifyDB.recordHeal),
        healHolder
    ))
end

local function PrintBatchLine(kind, count, sum, isCharRec, isGlobalRec, charData)
    if count <= 0 or not ScoopifyDB.chat then return end
    local color = (kind == "heal") and "|cff4ce68a" or (ScoopifyDB.color or DEFAULTS.color)
    local baseText
    if kind == "heal" then
        baseText = count == 1 and L.CRIT_HEAL_SINGLE or string.format(L.CRIT_HEAL_MULTI, count)
    else
        baseText = count == 1 and L.CRIT_SINGLE or string.format(L.CRIT_MULTI, count)
    end
    local sumText = ""
    if sum > 0 then
        local formattedSum = ns:FormatNumber(sum)
        sumText = count == 1
            and string.format(L.CRIT_AMOUNT, formattedSum)
            or string.format(L.CRIT_AMOUNT_TOTAL, formattedSum)
    end
    local recordText = ""
    if isGlobalRec then
        local label = (kind == "heal") and L.NEW_GLOBAL_HEAL_RECORD or L.NEW_GLOBAL_RECORD
        recordText = "|cffFFD100" .. label .. "|r" .. color
    elseif isCharRec then
        local label = (kind == "heal") and L.NEW_HEAL_RECORD or L.NEW_RECORD
        recordText = "|cffFFD100" .. label .. "|r" .. color
    end
    local curVal = (kind == "heal") and charData.currentHealScoops or charData.currentDamageScoops
    local charVal = (kind == "heal") and charData.healScoops or charData.damageScoops
    local totalVal = (kind == "heal") and ScoopifyDB.totalHealScoops or ScoopifyDB.totalDamageScoops
    local counterText = string.format(
        L.COUNTER_SUFFIX,
        ns:FormatNumber(curVal),
        ns:FormatNumber(charVal),
        ns:FormatNumber(totalVal)
    )
    print(color .. baseText .. sumText .. recordText .. counterText .. "|r")
end

local function FlushMessages()
    batchTimer = nil
    local dmgCount = critBatch.damageCount
    local healCount = critBatch.healCount
    local totalCount = dmgCount + healCount
    if totalCount <= 0 then return end

    local charData = ns:GetCharData()
    local dmgSum = critBatch.damageSum
    local dmgCharRec = critBatch.damageCharRecord
    local dmgGlobalRec = critBatch.damageGlobalRecord
    local healSum = critBatch.healSum
    local healCharRec = critBatch.healCharRecord
    local healGlobalRec = critBatch.healGlobalRecord

    critBatch.damageCount = 0
    critBatch.damageSum = 0
    critBatch.damageCharRecord = false
    critBatch.damageGlobalRecord = false
    critBatch.healCount = 0
    critBatch.healSum = 0
    critBatch.healCharRecord = false
    critBatch.healGlobalRecord = false

    ScoopifyDB.totalScoops = (ScoopifyDB.totalScoops or 0) + totalCount
    ScoopifyDB.totalDamageScoops = (ScoopifyDB.totalDamageScoops or 0) + dmgCount
    ScoopifyDB.totalHealScoops = (ScoopifyDB.totalHealScoops or 0) + healCount

    charData.scoops = (charData.scoops or 0) + totalCount
    charData.damageScoops = (charData.damageScoops or 0) + dmgCount
    charData.healScoops = (charData.healScoops or 0) + healCount

    charData.currentScoops = (charData.currentScoops or 0) + totalCount
    charData.currentDamageScoops = (charData.currentDamageScoops or 0) + dmgCount
    charData.currentHealScoops = (charData.currentHealScoops or 0) + healCount

    ns.sessionScoops = (ns.sessionScoops or 0) + totalCount

    local anyRecord = dmgCharRec or dmgGlobalRec or healCharRec or healGlobalRec
    local flashKind = (healCount > 0 and dmgCount == 0) and "heal" or "damage"

    if ns.UI and ns.UI.Update then
        ns.UI:Update()
    end
    if ns.UI and ns.UI.Flash then
        ns.UI:Flash(anyRecord, flashKind)
    end
    if ns.Options and ns.Options.RefreshSummary then
        ns.Options:RefreshSummary()
    end

    PrintBatchLine("damage", dmgCount, dmgSum, dmgCharRec, dmgGlobalRec, charData)
    PrintBatchLine("heal", healCount, healSum, healCharRec, healGlobalRec, charData)
end

function ns:RegisterCrit(amount, kind)
    kind = (kind == "heal") and "heal" or "damage"
    if kind == "damage" and ScoopifyDB.trackDamage == false then return end
    if kind == "heal" and ScoopifyDB.trackHeal == false then return end

    local charData = self:GetCharData()
    local isRecord = false

    if kind == "heal" then
        critBatch.healCount = critBatch.healCount + 1
        if amount and amount > 0 then
            critBatch.healSum = critBatch.healSum + amount
            if amount > (charData.recordHeal or 0) then
                charData.recordHeal = amount
                critBatch.healCharRecord = true
                isRecord = true
            end
            if amount > (ScoopifyDB.recordHeal or 0) then
                ScoopifyDB.recordHeal = amount
                ScoopifyDB.recordHealChar = charData.name
                critBatch.healGlobalRecord = true
                isRecord = true
            end
        end
    else
        critBatch.damageCount = critBatch.damageCount + 1
        if amount and amount > 0 then
            critBatch.damageSum = critBatch.damageSum + amount
            if amount > (charData.record or 0) then
                charData.record = amount
                critBatch.damageCharRecord = true
                isRecord = true
            end
            if amount > (ScoopifyDB.recordPlayer or 0) then
                ScoopifyDB.recordPlayer = amount
                ScoopifyDB.recordChar = charData.name
                critBatch.damageGlobalRecord = true
                isRecord = true
            end
        end
    end

    local now = GetTime and GetTime() or 0
    if (now - lastSoundTime) > SOUND_THROTTLE then
        self.Sounds:PlayForCrit(isRecord, false, kind)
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
            ns:RegisterCrit(ReadNumber(arg12), "damage")
        end
    elseif subevent == "RANGE_DAMAGE" or subevent == "SPELL_DAMAGE" or subevent == "SPELL_PERIODIC_DAMAGE" then
        if ReadValue(arg21) == true then
            ns:RegisterCrit(ReadNumber(arg15), "damage")
        end
    elseif subevent == "SPELL_HEAL" or subevent == "SPELL_PERIODIC_HEAL" then
        if ReadValue(arg18) == true then
            ns:RegisterCrit(ReadNumber(arg15), "heal")
        end
    end
end

local function IsGroupUnit(unit)
    return type(unit) == "string" and (unit:match("^party%d+$") ~= nil or unit:match("^raid%d+$") ~= nil)
end

local function HandleUnitCombat(unit, action, flag, amount)
    if not ScoopifyDB or not ScoopifyDB.active then return end
    if ns:IsCLEUActive() then return end

    flag = ReadValue(flag)
    if flag ~= "CRITICAL" then return end

    unit = ReadValue(unit)
    action = ReadValue(action)
    if not unit or not action then return end

    if action == "WOUND" then
        if ScoopifyDB.trackDamage == false then return end
        if unit ~= "target" then return end
        if UnitAffectingCombat and not UnitAffectingCombat("player") then return end

        if ScoopifyDB.groupFilter == "always" then
            ns:RegisterCrit(ReadNumber(amount), "damage")
        else
            local inGroup = IsInGroup and IsInGroup()
            local isTargetOfTarget = UnitIsUnit and UnitIsUnit("targettarget", "player")
            local hasTargetOfTarget = UnitExists and UnitExists("targettarget")
            if not inGroup or isTargetOfTarget or not hasTargetOfTarget then
                ns:RegisterCrit(ReadNumber(amount), "damage")
            end
        end
    elseif action == "HEAL" then
        if ScoopifyDB.trackHeal == false then return end

        local inGroup = IsInGroup and IsInGroup()
        local isSelf = (unit == "player")
        local isFriendlyTarget = (unit == "target")
            and (not UnitIsFriend or UnitIsFriend("player", "target"))
            and (not UnitIsUnit or not UnitIsUnit("target", "player"))
        local isPet = (unit == "pet") and (not UnitIsUnit or not UnitIsUnit("pet", "target"))
        local isGroupMember = IsGroupUnit(unit)
            and (not UnitIsUnit or (not UnitIsUnit(unit, "player") and not UnitIsUnit(unit, "target")))

        if not (isSelf or isFriendlyTarget or isPet or isGroupMember) then
            return
        end

        if not inGroup then
            if isSelf or isFriendlyTarget or isPet then
                ns:RegisterCrit(ReadNumber(amount), "heal")
            end
        elseif ScoopifyDB.groupFilter == "always" then
            ns:RegisterCrit(ReadNumber(amount), "heal")
        else
            -- Conservative group mode: count heals shortly after the player finishes casting a spell
            local now = GetTime and GetTime() or 0
            if (isSelf or isFriendlyTarget or isPet) and (now - lastPlayerSpellCastTime) <= HEAL_CAST_WINDOW then
                ns:RegisterCrit(ReadNumber(amount), "heal")
            end
        end
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("UNIT_COMBAT")
if eventFrame.RegisterUnitEvent then
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
else
    eventFrame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
end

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
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit = ReadValue((...))
        if unit == "player" then
            lastPlayerSpellCastTime = GetTime and GetTime() or 0
        end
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
        ns:TestCrit(rest:lower() == "heal" and "heal" or "damage")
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
