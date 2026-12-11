local addonName, ns = ...
local L = ns.L

ns.VERSION = "1.6.0"
ns.sessionScoops = 0
ns.sessionHits = 0
ns.sessionCrits = 0
ns.currentStreak = 0

local DEFAULT_SOUND_THROTTLE = 0.1
local BATCH_INTERVAL = 0.3
local DAMAGE_SPELL_WINDOW = 1.6
local HEAL_CAST_WINDOW = 1.5
local CHANNEL_GRACE_WINDOW = 0.35
local STAT_COMBAT_CATEGORY = 141
local STAT_LARGEST_HIT = 193
local STAT_LARGEST_HEAL = 189
local STAT_CRIT_WINDOW = 5.0

local SCHOOL_PHYSICAL = 1
local SCHOOL_HOLY = 2
local SCHOOL_FIRE = 4
local SCHOOL_NATURE = 8
local SCHOOL_FROST = 16
local SCHOOL_SHADOW = 32
local SCHOOL_ARCANE = 64
local SCHOOL_MAGIC = SCHOOL_HOLY + SCHOOL_FIRE + SCHOOL_NATURE + SCHOOL_FROST + SCHOOL_SHADOW + SCHOOL_ARCANE
local SCHOOL_ALL = SCHOOL_PHYSICAL + SCHOOL_MAGIC

local CLASS_DAMAGE_SCHOOLS = {
    WARRIOR = SCHOOL_PHYSICAL,
    ROGUE = SCHOOL_PHYSICAL + SCHOOL_NATURE,
    HUNTER = SCHOOL_PHYSICAL + SCHOOL_ARCANE + SCHOOL_NATURE + SCHOOL_FIRE,
    MAGE = SCHOOL_FIRE + SCHOOL_FROST + SCHOOL_ARCANE,
    PRIEST = SCHOOL_SHADOW + SCHOOL_HOLY,
    WARLOCK = SCHOOL_SHADOW + SCHOOL_FIRE,
    PALADIN = SCHOOL_PHYSICAL + SCHOOL_HOLY,
    SHAMAN = SCHOOL_PHYSICAL + SCHOOL_NATURE + SCHOOL_FIRE + SCHOOL_FROST,
    DRUID = SCHOOL_PHYSICAL + SCHOOL_NATURE + SCHOOL_ARCANE,
    DEATHKNIGHT = SCHOOL_PHYSICAL + SCHOOL_FROST + SCHOOL_SHADOW,
    MONK = SCHOOL_PHYSICAL + SCHOOL_NATURE,
    DEMONHUNTER = SCHOOL_PHYSICAL + SCHOOL_FIRE + SCHOOL_SHADOW + SCHOOL_ARCANE,
    EVOKER = SCHOOL_FIRE + SCHOOL_NATURE + SCHOOL_FROST + SCHOOL_ARCANE,
}

local DEFAULTS = {
    schemaVersion = 4,
    active = true,
    chat = true,
    showUI = true,
    lockUI = false,
    autoHideMenu = true,
    trackDamage = true,
    trackHeal = true,
    trackDots = true,
    trackHots = true,
    trackAutoAttacks = true,
    trackPets = false,
    minDamage = 0,
    minHeal = 0,
    spellFilterMode = "off", -- "off", "blacklist", "whitelist"
    spellFilterList = {},
    targetBlacklist = {},
    ignoreOverheal = false,
    ignoreTrivialTargets = false,
    showSpellTooltips = true,
    showRecordBanner = true,
    showStreak = false,
    announceChannel = "none", -- "none", "SAY", "EMOTE", "PARTY", "RAID", "GUILD"
    autoScreenshot = false,
    combatOnly = false,
    muteInRaid = false,
    muteInDungeon = false,
    pvpOnly = false,
    minimapButton = false,
    soundThrottle = 0.1,
    soundChance = 100,
    showCurrent = true,
    showDamage = true,
    showHeal = true,
    showRecords = false,
    showCharTotal = false,
    showAccountTotal = false,
    color = "|cff00CCFF",
    colorScheme = "classic", -- "classic", "velvet_rose", "vivid_rose"
    uiPoint = "CENTER",
    uiRelativePoint = "CENTER",
    uiX = 0,
    uiY = 150,
    uiWidth = 248,
    channel = "Master", -- "Master", "SFX", "Dialog"
    soundMode = "single", -- "single", "random", "per_char"
    soundId = "scoops_classic",
    healSoundId = "none",
    recordSoundId = "none",
    groupFilter = "smart", -- "smart", "aggro", "always"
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
local lastDamageCritTime = -999
local lastHealCritTime = -999
local lastAutoAttackCritTime = -999
local lastAutoRepeatCritTime = -999
local isAutoAttacking = false
local isAutoRepeating = false
local activeChannel = nil
local channelGraceUntil = 0
local pendingDamageCasts = {}
local pendingHealCasts = {}
local castTargetsByGUID = {}
local spellInfoCache = {}
local statIndexCache = {}
local debugMode = false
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

function ns:GetColorScheme()
    if ScoopifyDB then
        if ScoopifyDB.colorScheme == "velvet_rose" or ScoopifyDB.colorScheme == "vivid_rose" then
            return ScoopifyDB.colorScheme
        end
    end
    return "classic"
end

function ns:GetColorSchemeLabel(scheme)
    local active = scheme or self:GetColorScheme()
    if active == "velvet_rose" then
        return L.SCHEME_VELVET_ROSE
    elseif active == "vivid_rose" then
        return L.SCHEME_VIVID_ROSE
    end
    return L.SCHEME_CLASSIC
end

function ns:GetChatColor(kind)
    local scheme = self:GetColorScheme()
    if scheme == "velvet_rose" then
        if kind == "heal" then
            return "|cff9EE6C8"
        elseif kind == "record" then
            return "|cffF5C2D1"
        end
        return "|cffF49AC1"
    elseif scheme == "vivid_rose" then
        if kind == "heal" then
            return "|cff72f5c8"
        elseif kind == "record" then
            return "|cffFFE2B8"
        end
        return "|cffFF6BB8"
    end
    if kind == "heal" then
        return "|cff4ce68a"
    elseif kind == "record" then
        return "|cffFFD100"
    end
    return (ScoopifyDB and ScoopifyDB.color) or DEFAULTS.color
end

function ns:Print(msg)
    local color = self:GetChatColor("prefix")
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

local function ParseStatisticNumber(raw)
    raw = ReadValue(raw)
    if type(raw) == "number" then
        return math.floor(raw + 0.5)
    end
    if type(raw) ~= "string" then return nil end
    -- Combat hit/heal statistics are always whole numbers; strip locale thousand separators first
    -- so German strings like "1.250" are parsed as 1250 rather than the float 1.25.
    local cleaned = raw:gsub("[%.,%s\194\160]", "")
    return tonumber(cleaned)
end

local function ReadBlizzardStatistic(statID)
    if type(GetStatistic) ~= "function" then return nil end
    local ok, raw = pcall(GetStatistic, statID)
    if ok then
        local val = ParseStatisticNumber(raw)
        if val and val > 0 then
            return val
        end
    end
    -- Fallback: 2-arg form GetStatistic(categoryID, index) used by Blizzard_Statistics (WoW Forever)
    local cachedIdx = statIndexCache[statID]
    if cachedIdx then
        local okRow, rowQty, skip, rowID = pcall(GetStatistic, STAT_COMBAT_CATEGORY, cachedIdx)
        if okRow and not skip and rowID == statID then
            local val = ParseStatisticNumber(rowQty)
            if val and val > 0 then
                return val
            end
            return nil
        end
        statIndexCache[statID] = nil
    end
    if type(GetCategoryNumAchievements) == "function" then
        local okCount, numStats = pcall(GetCategoryNumAchievements, STAT_COMBAT_CATEGORY)
        if okCount and type(numStats) == "number" and numStats > 0 then
            for i = 1, numStats do
                local okRow, rowQty, skip, rowID = pcall(GetStatistic, STAT_COMBAT_CATEGORY, i)
                if okRow and not skip and rowID == statID then
                    statIndexCache[statID] = i
                    local val = ParseStatisticNumber(rowQty)
                    if val and val > 0 then
                        return val
                    end
                    break
                end
            end
        end
    end
    return nil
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
    if prevSchema < 3 then
        ScoopifyDB.autoHideMenu = true
        ScoopifyDB.showCharTotal = false
        ScoopifyDB.showAccountTotal = false
        ScoopifyDB.showRecords = false
    end
    if prevSchema < 4 then
        ScoopifyDB.groupFilter = "smart"
    end
    if type(ScoopifyDB.spellFilterList) ~= "table" then ScoopifyDB.spellFilterList = {} end
    if type(ScoopifyDB.targetBlacklist) ~= "table" then ScoopifyDB.targetBlacklist = {} end
    ScoopifyDB.soundThrottle = math.max(0, math.min(10, tonumber(ScoopifyDB.soundThrottle) or DEFAULT_SOUND_THROTTLE))
    ScoopifyDB.soundChance = math.max(1, math.min(100, math.floor(tonumber(ScoopifyDB.soundChance) or 100)))
    ScoopifyDB.minDamage = math.max(0, math.floor(tonumber(ScoopifyDB.minDamage) or 0))
    ScoopifyDB.minHeal = math.max(0, math.floor(tonumber(ScoopifyDB.minHeal) or 0))
    if ScoopifyDB.colorScheme ~= "classic"
        and ScoopifyDB.colorScheme ~= "velvet_rose"
        and ScoopifyDB.colorScheme ~= "vivid_rose"
    then
        ScoopifyDB.colorScheme = DEFAULTS.colorScheme
    end
    ScoopifyDB.schemaVersion = 4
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
    entry.bestStreak = tonumber(entry.bestStreak) or 0
    if type(entry.spellRecords) ~= "table" then entry.spellRecords = {} end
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
    charData.bestStreak = 0
    charData.spellRecords = {}
    charData.statHitBaseline = ReadBlizzardStatistic(STAT_LARGEST_HIT) or 0
    charData.statHealBaseline = ReadBlizzardStatistic(STAT_LARGEST_HEAL) or 0
    self.sessionScoops = 0
    self.sessionHits = 0
    self.sessionCrits = 0
    self.currentStreak = 0
    self:Print(string.format(L.RESET_CHAR_DONE, charData.name))
    self:NotifyVisuals()
end

function ns:ResetAll()
    self:EnsureDB()
    local currentKey = self:GetCharKey()
    local currentHitStat = ReadBlizzardStatistic(STAT_LARGEST_HIT) or 0
    local currentHealStat = ReadBlizzardStatistic(STAT_LARGEST_HEAL) or 0
    ScoopifyDB.totalScoops = 0
    ScoopifyDB.totalDamageScoops = 0
    ScoopifyDB.totalHealScoops = 0
    ScoopifyDB.recordPlayer = 0
    ScoopifyDB.recordChar = ""
    ScoopifyDB.recordHeal = 0
    ScoopifyDB.recordHealChar = ""
    self.sessionScoops = 0
    self.sessionHits = 0
    self.sessionCrits = 0
    self.currentStreak = 0
    for key, charData in pairs(ScoopifyDB.characters) do
        if type(charData) == "table" then
            charData.currentScoops = 0
            charData.currentDamageScoops = 0
            charData.currentHealScoops = 0
            charData.scoops = 0
            charData.damageScoops = 0
            charData.healScoops = 0
            charData.record = 0
            charData.recordHeal = 0
            charData.bestStreak = 0
            charData.spellRecords = {}
            if key == currentKey then
                charData.statHitBaseline = currentHitStat
                charData.statHealBaseline = currentHealStat
            end
        end
    end
    self:Print(L.RESET_ALL_DONE)
    self:NotifyVisuals()
end

function ns:SyncRecordsFromStatistics(allowAnnounce)
    if not ScoopifyDB then return false end
    local charData = self:GetCharData()
    local now = GetTime and GetTime() or 0
    local changed = false
    local dmgCharRec, dmgGlobalRec, dmgVal = false, false, nil
    local healCharRec, healGlobalRec, healVal = false, false, nil

    if ScoopifyDB.trackDamage ~= false then
        local statHit = ReadBlizzardStatistic(STAT_LARGEST_HIT)
        local baseline = tonumber(charData.statHitBaseline) or 0
        if statHit and statHit > baseline and statHit > (charData.record or 0) then
            charData.record = statHit
            dmgCharRec = true
            dmgVal = statHit
            changed = true
            if statHit > (ScoopifyDB.recordPlayer or 0) then
                ScoopifyDB.recordPlayer = statHit
                ScoopifyDB.recordChar = charData.name
                dmgGlobalRec = true
            end
        end
    end

    if ScoopifyDB.trackHeal ~= false then
        local statHeal = ReadBlizzardStatistic(STAT_LARGEST_HEAL)
        local baseline = tonumber(charData.statHealBaseline) or 0
        if statHeal and statHeal > baseline and statHeal > (charData.recordHeal or 0) then
            charData.recordHeal = statHeal
            healCharRec = true
            healVal = statHeal
            changed = true
            if statHeal > (ScoopifyDB.recordHeal or 0) then
                ScoopifyDB.recordHeal = statHeal
                ScoopifyDB.recordHealChar = charData.name
                healGlobalRec = true
            end
        end
    end

    if not changed then
        return false
    end

    if allowAnnounce and ScoopifyDB.active then
        local announceDmg = dmgCharRec and ((now - lastDamageCritTime) <= STAT_CRIT_WINDOW)
        local announceHeal = healCharRec and ((now - lastHealCritTime) <= STAT_CRIT_WINDOW)

        if announceDmg then
            if batchTimer and critBatch.damageCount > 0 then
                if critBatch.damageSum == 0 then
                    critBatch.damageSum = dmgVal
                end
                critBatch.damageCharRecord = true
                if dmgGlobalRec then critBatch.damageGlobalRecord = true end
            else
                if ScoopifyDB.chat then
                    local label = (dmgGlobalRec and L.NEW_GLOBAL_RECORD or L.NEW_RECORD):match("^%s*(.-)%s*$")
                    local color = self:GetChatColor("damage")
                    local recColor = self:GetChatColor("record")
                    print(color .. "[Scoopify]|r " .. recColor .. label .. "|r " .. self:FormatNumber(dmgVal))
                end
                if self.UI and self.UI.Flash then
                    self.UI:Flash(true, "damage")
                end
                if ScoopifyDB.recordSoundId and ScoopifyDB.recordSoundId ~= "none" then
                    self.Sounds:PlayForCrit(true, false, "damage")
                end
            end
        end

        if announceHeal then
            if batchTimer and critBatch.healCount > 0 then
                if critBatch.healSum == 0 then
                    critBatch.healSum = healVal
                end
                critBatch.healCharRecord = true
                if healGlobalRec then critBatch.healGlobalRecord = true end
            else
                if ScoopifyDB.chat then
                    local label = (healGlobalRec and L.NEW_GLOBAL_HEAL_RECORD or L.NEW_HEAL_RECORD):match("^%s*(.-)%s*$")
                    local healColor = self:GetChatColor("heal")
                    local recColor = self:GetChatColor("record")
                    print(healColor .. "[Scoopify]|r " .. recColor .. label .. "|r " .. self:FormatNumber(healVal))
                end
                if self.UI and self.UI.Flash then
                    self.UI:Flash(true, "heal")
                end
                if ScoopifyDB.recordSoundId and ScoopifyDB.recordSoundId ~= "none" then
                    self.Sounds:PlayForCrit(true, false, "heal")
                end
            end
        end
    end

    self:NotifyVisuals()
    return true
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
    local color = ns:GetChatColor(kind)
    local recColor = ns:GetChatColor("record")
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
        recordText = recColor .. label .. "|r" .. color
    elseif isCharRec then
        local label = (kind == "heal") and L.NEW_HEAL_RECORD or L.NEW_RECORD
        recordText = recColor .. label .. "|r" .. color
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
    local dmgCount = critBatch.damageCount
    local healCount = critBatch.healCount
    if (dmgCount > 0 and critBatch.damageSum == 0) or (healCount > 0 and critBatch.healSum == 0) then
        ns:SyncRecordsFromStatistics(true)
    end
    batchTimer = nil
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

local pendingAnnouncements = {}
local tooltipHookInstalled = false

local function HasFlag(flags, mask)
    if type(flags) ~= "number" or type(mask) ~= "number" then return false end
    if bit and bit.band then return bit.band(flags, mask) ~= 0 end
    return math.floor(flags / mask) % 2 == 1
end

local function ShouldPlaySoundInContext()
    if not ScoopifyDB then return false end
    if ScoopifyDB.combatOnly and UnitAffectingCombat and not UnitAffectingCombat("player") then
        return false
    end
    if (ScoopifyDB.muteInRaid or ScoopifyDB.muteInDungeon or ScoopifyDB.pvpOnly) and IsInInstance then
        local ok, inInst, instType = pcall(IsInInstance)
        if ok then
            if ScoopifyDB.muteInRaid and instType == "raid" then return false end
            if ScoopifyDB.muteInDungeon and instType == "party" then return false end
            if ScoopifyDB.pvpOnly and instType ~= "pvp" and instType ~= "arena" then
                if not (UnitIsPVP and UnitIsPVP("player")) then return false end
            end
        end
    end
    return true
end

local function IsSpellAllowed(spellID, spellName)
    if not ScoopifyDB then return true end
    local mode = ScoopifyDB.spellFilterMode or "off"
    if mode == "off" then return true end
    local list = ScoopifyDB.spellFilterList
    if type(list) ~= "table" then return mode ~= "whitelist" end
    local matched = false
    if spellID and (list[spellID] or list[tostring(spellID)]) then
        matched = true
    elseif type(spellName) == "string" and spellName ~= "" then
        if list[spellName] or list[spellName:lower()] then
            matched = true
        end
    end
    if mode == "blacklist" then return not matched end
    if mode == "whitelist" then return matched end
    return true
end

local function IsTargetBlacklistedForRecord(destName)
    if not ScoopifyDB then return false end
    if type(destName) == "string" and destName ~= "" and type(ScoopifyDB.targetBlacklist) == "table" then
        if ScoopifyDB.targetBlacklist[destName] or ScoopifyDB.targetBlacklist[destName:lower()] then
            return true
        end
    end
    if ScoopifyDB.ignoreTrivialTargets and UnitIsTrivial then
        local ok, triv = pcall(UnitIsTrivial, "target")
        if ok and not IsSecret(triv) and triv then
            return true
        end
    end
    return false
end

local function FlushPendingAnnouncements()
    if #pendingAnnouncements == 0 then return end
    local ch = ScoopifyDB and ScoopifyDB.announceChannel or "none"
    local queue = pendingAnnouncements
    pendingAnnouncements = {}
    if ch == "none" or type(SendChatMessage) ~= "function" then return end
    -- Guard group channels when solo
    if (ch == "PARTY" and IsInGroup and not IsInGroup()) or (ch == "RAID" and IsInRaid and not IsInRaid()) then
        return
    end
    for _, line in ipairs(queue) do
        pcall(SendChatMessage, line, ch)
    end
end

local function QueueRecordAnnouncement(kind, spellName, amount, destName)
    if not ScoopifyDB or (ScoopifyDB.announceChannel or "none") == "none" then return end
    local kindLbl = (kind == "heal") and L.HUD_HEAL_FULL or L.HUD_DAMAGE_FULL
    local what = spellName or kindLbl
    local amtStr = ns:FormatNumber(amount or 0)
    if type(destName) == "string" and destName ~= "" then
        amtStr = amtStr .. " vs " .. destName
    end
    local line = string.format(L.ANNOUNCE_RECORD, kindLbl, what, amtStr)
    if UnitAffectingCombat and UnitAffectingCombat("player") then
        pendingAnnouncements[#pendingAnnouncements + 1] = line
    else
        pendingAnnouncements[#pendingAnnouncements + 1] = line
        FlushPendingAnnouncements()
    end
end

local function RecordSpellHit(charData, spellName, spellID, amount, isCrit, kind, destName)
    if not charData or not spellName or spellName == "" or not amount or amount <= 0 then return false end
    if IsTargetBlacklistedForRecord(destName) then return false end
    charData.spellRecords = charData.spellRecords or {}
    local rec = charData.spellRecords[spellName]
    if type(rec) ~= "table" then
        rec = { crit = 0, normal = 0, spellID = spellID, isHeal = (kind == "heal") }
        charData.spellRecords[spellName] = rec
    end
    if spellID and not rec.spellID then rec.spellID = spellID end
    local isNewSpellRecord = false
    if isCrit then
        if amount > (rec.crit or 0) then
            rec.crit = amount
            rec.critTarget = destName
            rec.critTime = time and time() or 0
            isNewSpellRecord = true
        end
    else
        if amount > (rec.normal or 0) then
            rec.normal = amount
            rec.normalTarget = destName
            rec.normalTime = time and time() or 0
        end
    end
    return isNewSpellRecord
end

local function AppendSpellTooltipRecord(tooltip, spellName, spellID)
    if not tooltip or not ScoopifyDB or ScoopifyDB.showSpellTooltips == false then return end
    local charData = ns:GetCharData()
    local recs = charData and charData.spellRecords
    if type(recs) ~= "table" then return end
    local rec = spellName and recs[spellName]
    if not rec and spellID then
        for _, r in pairs(recs) do
            if type(r) == "table" and r.spellID == spellID then
                rec = r
                break
            end
        end
    end
    if not rec or ((rec.crit or 0) <= 0 and (rec.normal or 0) <= 0) then return end
    tooltip:AddLine(" ")
    tooltip:AddLine(L.TT_SPELL_REC_HEADER, 1, 0.82, 0)
    if (rec.crit or 0) > 0 then
        local tgt = (type(rec.critTarget) == "string" and rec.critTarget ~= "") and (" (" .. rec.critTarget .. ")") or ""
        tooltip:AddLine(string.format(L.TT_SPELL_REC_CRIT, ns:FormatNumber(rec.crit), tgt), 1, 0.9, 0.4)
    end
    if (rec.normal or 0) > 0 then
        local tgt = (type(rec.normalTarget) == "string" and rec.normalTarget ~= "") and (" (" .. rec.normalTarget .. ")") or ""
        tooltip:AddLine(string.format(L.TT_SPELL_REC_NORM, ns:FormatNumber(rec.normal), tgt), 0.85, 0.85, 0.85)
    end
end

local function InstallSpellTooltipHook()
    if tooltipHookInstalled then return end
    tooltipHookInstalled = true
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Spell then
        pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Spell, function(tooltip, data)
            local sid = data and data.id
            local sname = sid and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(sid) or (sid and GetSpellInfo and GetSpellInfo(sid))
            AppendSpellTooltipRecord(tooltip, sname, sid)
        end)
    elseif GameTooltip and GameTooltip.HookScript then
        pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetSpell", function(tooltip)
            local ok, sname, sid = pcall(tooltip.GetSpell, tooltip)
            if ok then AppendSpellTooltipRecord(tooltip, sname, sid) end
        end)
    end
end

function ns:RegisterCrit(amount, kind, meta)
    kind = (kind == "heal") and "heal" or "damage"
    if kind == "damage" and ScoopifyDB.trackDamage == false then return end
    if kind == "heal" and ScoopifyDB.trackHeal == false then return end

    -- Min damage/heal threshold check (only when amount is known & non-secret).
    if type(amount) == "number" and amount > 0 then
        if kind == "damage" and (ScoopifyDB.minDamage or 0) > 0 and amount < ScoopifyDB.minDamage then return end
        if kind == "heal" and (ScoopifyDB.minHeal or 0) > 0 and amount < ScoopifyDB.minHeal then return end
    end

    local charData = self:GetCharData()
    local isRecord = false
    local isSpellRecord = false
    local now = GetTime and GetTime() or 0
    local spellName = meta and meta.spellName
    local spellID = meta and meta.spellID
    local destName = meta and meta.destName
    local allowRecord = not IsTargetBlacklistedForRecord(destName)

    self.sessionCrits = (self.sessionCrits or 0) + 1
    self.currentStreak = (self.currentStreak or 0) + 1
    if self.currentStreak > (charData.bestStreak or 0) then
        charData.bestStreak = self.currentStreak
    end

    if spellName and amount and amount > 0 and allowRecord then
        isSpellRecord = RecordSpellHit(charData, spellName, spellID, amount, true, kind, destName)
    end

    if kind == "heal" then
        lastHealCritTime = now
        critBatch.healCount = critBatch.healCount + 1
        if amount and amount > 0 then
            critBatch.healSum = critBatch.healSum + amount
            if allowRecord and amount > (charData.recordHeal or 0) then
                charData.recordHeal = amount
                critBatch.healCharRecord = true
                isRecord = true
            end
            if allowRecord and amount > (ScoopifyDB.recordHeal or 0) then
                ScoopifyDB.recordHeal = amount
                ScoopifyDB.recordHealChar = charData.name
                critBatch.healGlobalRecord = true
                isRecord = true
            end
        end
    else
        lastDamageCritTime = now
        critBatch.damageCount = critBatch.damageCount + 1
        if amount and amount > 0 then
            critBatch.damageSum = critBatch.damageSum + amount
            if allowRecord and amount > (charData.record or 0) then
                charData.record = amount
                critBatch.damageCharRecord = true
                isRecord = true
            end
            if allowRecord and amount > (ScoopifyDB.recordPlayer or 0) then
                ScoopifyDB.recordPlayer = amount
                ScoopifyDB.recordChar = charData.name
                critBatch.damageGlobalRecord = true
                isRecord = true
            end
        end
    end

    if isRecord then
        QueueRecordAnnouncement(kind, spellName, amount, destName)
        if ScoopifyDB.autoScreenshot and type(Screenshot) == "function" then
            pcall(Screenshot)
        end
    end
    if (isRecord or isSpellRecord) and ScoopifyDB.showRecordBanner ~= false and self.UI and self.UI.ShowRecordBanner then
        self.UI:ShowRecordBanner(kind, spellName, amount, destName, spellID)
    elseif (self.currentStreak == 3 or self.currentStreak == 5 or self.currentStreak == 10)
        and ScoopifyDB.showRecordBanner ~= false and self.UI and self.UI.ShowStreakBanner
    then
        self.UI:ShowStreakBanner(self.currentStreak)
    end

    local isMilestone = (self.currentStreak == 3 or self.currentStreak == 5 or self.currentStreak == 10)
    local throttle = tonumber(ScoopifyDB.soundThrottle)
    if throttle == nil then throttle = DEFAULT_SOUND_THROTTLE end
    local chance = tonumber(ScoopifyDB.soundChance) or 100
    local passesChance = isRecord or isMilestone or chance >= 100 or (math.random(1, 100) <= chance)
    if ShouldPlaySoundInContext() and passesChance and (now - lastSoundTime) >= throttle then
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

    local ok, _, subevent, _, sourceGUID, _, sourceFlags, _, _, destName, _, _, arg12, arg13, _, arg15, arg16, _, arg18, _, _, arg21 = pcall(getInfo)
    if not ok then return end

    subevent = ReadValue(subevent)
    sourceGUID = ReadValue(sourceGUID)
    sourceFlags = ReadNumber(sourceFlags)
    destName = ReadValue(destName)
    if not subevent or not sourceGUID then return end

    if not playerGUID and UnitGUID then
        playerGUID = UnitGUID("player")
    end
    local isPlayer = (playerGUID and sourceGUID == playerGUID)
    local isOwnPet = false
    if not isPlayer and ScoopifyDB.trackPets and sourceFlags then
        local mineMask = COMBATLOG_OBJECT_AFFILIATION_MINE or 0x00000001
        local petMask = COMBATLOG_OBJECT_TYPE_PET or 0x00001000
        local guardMask = COMBATLOG_OBJECT_TYPE_GUARDIAN or 0x00002000
        if HasFlag(sourceFlags, mineMask) and (HasFlag(sourceFlags, petMask) or HasFlag(sourceFlags, guardMask)) then
            isOwnPet = true
        end
    end
    if not isPlayer and not isOwnPet then return end

    local charData = ns:GetCharData()
    if subevent == "SWING_DAMAGE" then
        if ScoopifyDB.trackAutoAttacks == false then return end
        local amount = ReadNumber(arg12)
        local crit = (ReadValue(arg18) == true)
        ns.sessionHits = (ns.sessionHits or 0) + 1
        if crit then
            ns:RegisterCrit(amount, "damage", { spellName = "Auto Attack", destName = destName, isPet = isOwnPet })
        else
            ns.currentStreak = 0
            RecordSpellHit(charData, "Auto Attack", nil, amount, false, "damage", destName)
        end
    elseif subevent == "RANGE_DAMAGE" or subevent == "SPELL_DAMAGE" or subevent == "SPELL_PERIODIC_DAMAGE" then
        if subevent == "SPELL_PERIODIC_DAMAGE" and ScoopifyDB.trackDots == false then return end
        local spellID = ReadNumber(arg12)
        local spellName = ReadValue(arg13)
        if not IsSpellAllowed(spellID, spellName) then return end
        local amount = ReadNumber(arg15)
        local crit = (ReadValue(arg21) == true)
        ns.sessionHits = (ns.sessionHits or 0) + 1
        if crit then
            ns:RegisterCrit(amount, "damage", { spellID = spellID, spellName = spellName, destName = destName, isPet = isOwnPet })
        else
            ns.currentStreak = 0
            RecordSpellHit(charData, spellName, spellID, amount, false, "damage", destName)
        end
    elseif subevent == "SPELL_HEAL" or subevent == "SPELL_PERIODIC_HEAL" then
        if subevent == "SPELL_PERIODIC_HEAL" and ScoopifyDB.trackHots == false then return end
        local spellID = ReadNumber(arg12)
        local spellName = ReadValue(arg13)
        if not IsSpellAllowed(spellID, spellName) then return end
        local amount = ReadNumber(arg15)
        local overheal = ReadNumber(arg16) or 0
        if ScoopifyDB.ignoreOverheal and amount and amount > 0 and overheal >= amount then
            return
        end
        local crit = (ReadValue(arg18) == true)
        ns.sessionHits = (ns.sessionHits or 0) + 1
        if crit then
            ns:RegisterCrit(amount, "heal", { spellID = spellID, spellName = spellName, destName = destName, isPet = isOwnPet })
        else
            ns.currentStreak = 0
            RecordSpellHit(charData, spellName, spellID, amount, false, "heal", destName)
        end
    end
end

local function IsGroupUnit(unit)
    return type(unit) == "string" and (unit:match("^party%d+$") ~= nil or unit:match("^raid%d+$") ~= nil)
end

local function DebugLog(msg)
    if debugMode then
        ns:Print("|cffaaaaaa[Debug]|r " .. tostring(msg))
    end
end

local function HasSchoolOverlap(maskA, maskB)
    if not maskA or maskA == 0 or not maskB or maskB == 0 then
        return true
    end
    if bit and bit.band then
        return bit.band(maskA, maskB) ~= 0
    end
    local a, b = math.floor(maskA), math.floor(maskB)
    while a > 0 and b > 0 do
        if (a % 2 == 1) and (b % 2 == 1) then
            return true
        end
        a = math.floor(a / 2)
        b = math.floor(b / 2)
    end
    return false
end

local function GetPlayerClassFile()
    if UnitClass then
        local _, classFile = UnitClass("player")
        if classFile then return classFile end
    end
    return nil
end

local function GetPlayerClassSchoolMask()
    local classFile = GetPlayerClassFile()
    return (classFile and CLASS_DAMAGE_SCHOOLS[classFile]) or SCHOOL_ALL
end

local function ParseSchoolsFromDescription(desc)
    if type(desc) ~= "string" or desc == "" then return 0 end
    local lower = desc:lower()
    local mask = 0
    if lower:find("physical", 1, true)
        or lower:find("k\195\182rperlich", 1, true)
        or lower:find("weapon damage", 1, true)
        or lower:find("waffenschaden", 1, true)
        or lower:find("attack power", 1, true)
        or lower:find("angriffskraft", 1, true) then
        mask = mask + SCHOOL_PHYSICAL
    end
    if lower:find("holy", 1, true) or lower:find("heilig", 1, true) then
        mask = mask + SCHOOL_HOLY
    end
    if lower:find("fire", 1, true) or lower:find("feuer", 1, true) then
        mask = mask + SCHOOL_FIRE
    end
    if lower:find("nature", 1, true) or lower:find("natur", 1, true) then
        mask = mask + SCHOOL_NATURE
    end
    if lower:find("frost", 1, true) then
        mask = mask + SCHOOL_FROST
    end
    if lower:find("shadow", 1, true) or lower:find("schatten", 1, true) then
        mask = mask + SCHOOL_SHADOW
    end
    if lower:find("arcane", 1, true) or lower:find("arkan", 1, true) then
        mask = mask + SCHOOL_ARCANE
    end
    return mask
end

local function ClassifySpell(spellID)
    spellID = ReadNumber(spellID)
    if not spellID then
        return {
            name = "?",
            isDamage = true,
            isHeal = true,
            isMultiTarget = false,
            schoolMask = GetPlayerClassSchoolMask(),
        }
    end
    if spellInfoCache[spellID] then
        return spellInfoCache[spellID]
    end

    local name = nil
    local desc = nil
    local harmful = nil
    local helpful = nil

    if C_Spell then
        if C_Spell.GetSpellName then
            local ok, n = pcall(C_Spell.GetSpellName, spellID)
            if ok then name = ReadValue(n) end
        end
        if C_Spell.IsSpellHarmful then
            local ok, h = pcall(C_Spell.IsSpellHarmful, spellID)
            if ok then harmful = ReadValue(h) end
        end
        if C_Spell.IsSpellHelpful then
            local ok, h = pcall(C_Spell.IsSpellHelpful, spellID)
            if ok then helpful = ReadValue(h) end
        end
        if C_Spell.GetSpellDescription then
            local ok, d = pcall(C_Spell.GetSpellDescription, spellID)
            if ok then desc = ReadValue(d) end
        end
    end

    local lower = type(desc) == "string" and desc:lower() or ""
    local mentionsDamage = lower:find("damage", 1, true) ~= nil
        or lower:find("schaden", 1, true) ~= nil
        or lower:find("weapon", 1, true) ~= nil
        or lower:find("waffe", 1, true) ~= nil
    local mentionsHeal = lower:find("heal", 1, true) ~= nil
        or lower:find("heilt", 1, true) ~= nil
        or lower:find("heilung", 1, true) ~= nil
        or lower:find("gesundheit", 1, true) ~= nil
        or lower:find("health", 1, true) ~= nil
    local isMultiTarget = lower:find("nearby", 1, true) ~= nil
        or lower:find("chain", 1, true) ~= nil
        or lower:find("jumps", 1, true) ~= nil
        or lower:find("all enemies", 1, true) ~= nil
        or lower:find("all party", 1, true) ~= nil
        or lower:find("all friendly", 1, true) ~= nil
        or lower:find("springt", 1, true) ~= nil
        or lower:find("in der n\195\164he", 1, true) ~= nil
        or lower:find("alle feinde", 1, true) ~= nil
        or lower:find("alle gruppenmitglieder", 1, true) ~= nil
        or lower:find("mehrere", 1, true) ~= nil

    local isDamage = (harmful == true) or mentionsDamage
    local isHeal = (helpful == true) or mentionsHeal

    -- Unknown/uncached spell fallback: if neither API gave any signal, stay permissive
    if harmful == nil and helpful == nil and lower == "" then
        isDamage = true
        isHeal = true
    end

    local schoolMask = ParseSchoolsFromDescription(desc)
    if schoolMask == 0 then
        schoolMask = GetPlayerClassSchoolMask()
    end

    local info = {
        name = name or ("#" .. tostring(spellID)),
        isDamage = isDamage,
        isHeal = isHeal,
        isMultiTarget = isMultiTarget,
        schoolMask = schoolMask,
    }
    -- Cache once spell metadata/description is loaded
    if lower ~= "" or (harmful ~= nil and helpful ~= nil) then
        spellInfoCache[spellID] = info
    end
    return info
end

local function PrunePendingCasts(list, now)
    local writeIdx = 1
    for i = 1, #list do
        local entry = list[i]
        if entry.expires >= now and entry.uses > 0 then
            list[writeIdx] = entry
            writeIdx = writeIdx + 1
        end
    end
    for i = writeIdx, #list do
        list[i] = nil
    end
end

local function RecordPlayerSpellSent(targetName, castGUID)
    castGUID = ReadValue(castGUID)
    if not castGUID then return end
    local cleanTarget = ReadValue(targetName)
    if type(cleanTarget) == "string" and cleanTarget ~= "" then
        castTargetsByGUID[castGUID] = cleanTarget
    end
end

local function RecordPlayerSpellSucceeded(castGUID, spellID)
    local now = GetTime and GetTime() or 0
    lastPlayerSpellCastTime = now

    local targetName = nil
    castGUID = ReadValue(castGUID)
    if castGUID and castTargetsByGUID[castGUID] then
        targetName = castTargetsByGUID[castGUID]
        castTargetsByGUID[castGUID] = nil
    end

    local info = ClassifySpell(spellID)
    if info.isDamage then
        PrunePendingCasts(pendingDamageCasts, now)
        pendingDamageCasts[#pendingDamageCasts + 1] = {
            time = now,
            expires = now + DAMAGE_SPELL_WINDOW,
            schoolMask = info.schoolMask,
            uses = 1,
            name = info.name,
        }
    end
    if info.isHeal then
        PrunePendingCasts(pendingHealCasts, now)
        pendingHealCasts[#pendingHealCasts + 1] = {
            time = now,
            expires = now + HEAL_CAST_WINDOW,
            targetName = targetName,
            multi = info.isMultiTarget,
            uses = info.isMultiTarget and 8 or 1,
            name = info.name,
        }
    end
end

local function RecordPlayerChannelStart(spellID)
    local info = ClassifySpell(spellID)
    activeChannel = {
        isDamage = info.isDamage,
        isHeal = info.isHeal,
        schoolMask = info.schoolMask,
        name = info.name,
    }
    channelGraceUntil = 0
end

local function RecordPlayerChannelStop()
    if activeChannel then
        local now = GetTime and GetTime() or 0
        channelGraceUntil = now + CHANNEL_GRACE_WINDOW
    end
end

local function GetActiveChannel(now)
    if not activeChannel then return nil end
    if channelGraceUntil > 0 and now > channelGraceUntil then
        activeChannel = nil
        channelGraceUntil = 0
        return nil
    end
    return activeChannel
end

local function MatchSmartGroupDamage(schoolMask)
    local now = GetTime and GetTime() or 0
    local classMask = GetPlayerClassSchoolMask()
    local classFile = GetPlayerClassFile()

    -- 1) Active harmful channel (e.g. Mind Flay, Arcane Missiles, Blizzard, Volley)
    local ch = GetActiveChannel(now)
    if ch and ch.isDamage and HasSchoolOverlap(schoolMask, ch.schoolMask) then
        return true, "channel:" .. ch.name
    end

    -- 2) Pending harmful spell cast matching this exact school (consumes 1 slot per crit)
    PrunePendingCasts(pendingDamageCasts, now)
    for i = 1, #pendingDamageCasts do
        local cast = pendingDamageCasts[i]
        if HasSchoolOverlap(schoolMask, cast.schoolMask) then
            cast.uses = cast.uses - 1
            return true, "cast:" .. cast.name
        end
    end

    -- 3) Active melee auto-attack (Physical only, paced by actual weapon attack speed)
    if isAutoAttacking and HasSchoolOverlap(schoolMask, SCHOOL_PHYSICAL) then
        local mainSpeed, offSpeed = 2.0, nil
        if UnitAttackSpeed then
            local m, o = UnitAttackSpeed("player")
            m = ReadNumber(m)
            o = ReadNumber(o)
            if m and m > 0 then mainSpeed = m end
            if o and o > 0 then offSpeed = o end
        end
        local baseSpeed = (offSpeed and offSpeed > 0) and math.min(mainSpeed, offSpeed) * 0.55 or (mainSpeed * 0.65)
        local minInterval = math.max(0.45, baseSpeed)
        if (now - lastAutoAttackCritTime) >= minInterval then
            lastAutoAttackCritTime = now
            return true, "auto-attack"
        end
        return false, "auto-attack-paced"
    end

    -- 4) Active ranged Auto Shot (Hunter: Physical) or Wand Shoot (Caster: magic schools)
    if isAutoRepeating then
        local repeatMask = (classFile == "HUNTER") and SCHOOL_PHYSICAL or SCHOOL_MAGIC
        if HasSchoolOverlap(schoolMask, repeatMask) then
            local rangedSpeed = 1.6
            if UnitAttackSpeed then
                local _, _, r = UnitAttackSpeed("player")
                r = ReadNumber(r)
                if r and r > 0 then rangedSpeed = r end
            end
            local minInterval = math.max(0.5, rangedSpeed * 0.65)
            if (now - lastAutoRepeatCritTime) >= minInterval then
                lastAutoRepeatCritTime = now
                return true, "auto-repeat"
            end
            return false, "auto-repeat-paced"
        end
    end

    -- 5) Tank / solo-aggro fallback (only if school matches player's class and not pure-caster physical)
    local isTargetOfTarget = UnitIsUnit and UnitIsUnit("targettarget", "player")
    if isTargetOfTarget and HasSchoolOverlap(schoolMask, classMask) then
        if schoolMask == SCHOOL_PHYSICAL and not isAutoAttacking and classFile ~= "WARRIOR" and classFile ~= "ROGUE" and classFile ~= "HUNTER" and classFile ~= "PALADIN" and classFile ~= "DRUID" then
            return false, "caster-physical-ignored"
        end
        return true, "aggro-class-match"
    end

    return false, "no-matching-action"
end

local function MatchSmartGroupHeal(unit)
    local now = GetTime and GetTime() or 0

    -- 1) Active healing channel (e.g. Tranquility, Penance)
    local ch = GetActiveChannel(now)
    if ch and ch.isHeal then
        return true, "heal-channel:" .. ch.name
    end

    -- 2) Pending helpful spell cast (supports mouseover / raid frames on party1..4 & raid1..40)
    PrunePendingCasts(pendingHealCasts, now)
    if #pendingHealCasts == 0 then
        return false, "no-heal-cast"
    end

    local unitName = UnitName and ReadValue(UnitName(unit)) or nil

    -- First pass: exact target name match from UNIT_SPELLCAST_SENT
    if unitName and unitName ~= "" then
        for i = 1, #pendingHealCasts do
            local cast = pendingHealCasts[i]
            if cast.targetName and cast.targetName == unitName then
                cast.uses = cast.uses - 1
                return true, "heal-target:" .. cast.name
            end
        end
    end

    -- Second pass: multi-target heal (Chain Heal, Prayer of Healing) or cast without target name
    for i = 1, #pendingHealCasts do
        local cast = pendingHealCasts[i]
        if cast.multi or not cast.targetName or (now - cast.time) <= 0.35 then
            cast.uses = cast.uses - 1
            return true, "heal-cast:" .. cast.name
        end
    end

    return false, "heal-target-mismatch"
end

local function HandleUnitCombat(unit, action, flag, amount, schoolMask)
    if not ScoopifyDB or not ScoopifyDB.active then return end
    if ns:IsCLEUActive() then return end

    flag = ReadValue(flag)
    if flag ~= "CRITICAL" then return end

    unit = ReadValue(unit)
    action = ReadValue(action)
    if not unit or not action then return end
    schoolMask = ReadNumber(schoolMask)

    if action == "WOUND" then
        if ScoopifyDB.trackDamage == false then return end
        if unit ~= "target" then return end
        if UnitAffectingCombat and not UnitAffectingCombat("player") then return end

        local inGroup = IsInGroup and IsInGroup()
        local filter = ScoopifyDB.groupFilter or "smart"

        if not inGroup or filter == "always" then
            DebugLog("WOUND CRIT target school=" .. tostring(schoolMask or "?") .. " -> COUNT (" .. (inGroup and "always" or "solo") .. ")")
            ns:RegisterCrit(ReadNumber(amount), "damage")
        elseif filter == "aggro" then
            local isTargetOfTarget = UnitIsUnit and UnitIsUnit("targettarget", "player")
            local hasTargetOfTarget = UnitExists and UnitExists("targettarget")
            if isTargetOfTarget or not hasTargetOfTarget then
                DebugLog("WOUND CRIT target school=" .. tostring(schoolMask or "?") .. " -> COUNT (aggro)")
                ns:RegisterCrit(ReadNumber(amount), "damage")
            else
                DebugLog("WOUND CRIT target school=" .. tostring(schoolMask or "?") .. " -> SKIP (aggro)")
            end
        else
            local matched, reason = MatchSmartGroupDamage(schoolMask)
            DebugLog("WOUND CRIT target school=" .. tostring(schoolMask or "?") .. (matched and " -> COUNT (" or " -> SKIP (") .. tostring(reason) .. ")")
            if matched then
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

        local filter = ScoopifyDB.groupFilter or "smart"
        if not inGroup then
            if isSelf or isFriendlyTarget or isPet then
                DebugLog("HEAL CRIT " .. unit .. " -> COUNT (solo)")
                ns:RegisterCrit(ReadNumber(amount), "heal")
            end
        elseif filter == "always" then
            DebugLog("HEAL CRIT " .. unit .. " -> COUNT (always)")
            ns:RegisterCrit(ReadNumber(amount), "heal")
        elseif filter == "aggro" then
            local now = GetTime and GetTime() or 0
            if (isSelf or isFriendlyTarget or isPet) and (now - lastPlayerSpellCastTime) <= HEAL_CAST_WINDOW then
                DebugLog("HEAL CRIT " .. unit .. " -> COUNT (aggro-cast)")
                ns:RegisterCrit(ReadNumber(amount), "heal")
            else
                DebugLog("HEAL CRIT " .. unit .. " -> SKIP (aggro)")
            end
        else
            local matched, reason = MatchSmartGroupHeal(unit)
            DebugLog("HEAL CRIT " .. unit .. (matched and " -> COUNT (" or " -> SKIP (") .. tostring(reason) .. ")")
            if matched then
                ns:RegisterCrit(ReadNumber(amount), "heal")
            end
        end
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("PLAYER_ENTER_COMBAT")
eventFrame:RegisterEvent("PLAYER_LEAVE_COMBAT")
eventFrame:RegisterEvent("START_AUTOREPEAT_SPELL")
eventFrame:RegisterEvent("STOP_AUTOREPEAT_SPELL")
eventFrame:RegisterEvent("UNIT_COMBAT")
pcall(eventFrame.RegisterEvent, eventFrame, "CRITERIA_UPDATE")
if eventFrame.RegisterUnitEvent then
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
else
    eventFrame:RegisterEvent("UNIT_SPELLCAST_SENT")
    eventFrame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    eventFrame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
    eventFrame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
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
        ns:SyncRecordsFromStatistics(false)
        local charData = ns:GetCharData()
        InstallSpellTooltipHook()
        ns:NotifyVisuals()
        ns:Print(string.format(
            L.LOADED_MSG,
            ns.VERSION,
            ns:FormatNumber(charData.scoops),
            ns:FormatNumber(ScoopifyDB.totalScoops)
        ))
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns:SyncRecordsFromStatistics(false)
    elseif event == "CRITERIA_UPDATE" then
        ns:SyncRecordsFromStatistics(true)
    elseif event == "PLAYER_REGEN_ENABLED" then
        isAutoAttacking = false
        isAutoRepeating = false
        activeChannel = nil
        channelGraceUntil = 0
        pendingDamageCasts = {}
        pendingHealCasts = {}
        castTargetsByGUID = {}
        FlushPendingAnnouncements()
        ns:SyncRecordsFromStatistics(true)
    elseif event == "PLAYER_ENTER_COMBAT" then
        isAutoAttacking = true
    elseif event == "PLAYER_LEAVE_COMBAT" then
        isAutoAttacking = false
    elseif event == "START_AUTOREPEAT_SPELL" then
        isAutoRepeating = true
    elseif event == "STOP_AUTOREPEAT_SPELL" then
        isAutoRepeating = false
    elseif event == "UNIT_SPELLCAST_SENT" then
        local unit, targetName, castGUID = ...
        if ReadValue(unit) == "player" then
            RecordPlayerSpellSent(targetName, castGUID)
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, castGUID, spellID = ...
        if ReadValue(unit) == "player" then
            RecordPlayerSpellSucceeded(castGUID, spellID)
        end
    elseif event == "UNIT_SPELLCAST_CHANNEL_START" then
        local unit, _, spellID = ...
        if ReadValue(unit) == "player" then
            RecordPlayerChannelStart(spellID)
        end
    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        local unit = ReadValue((...))
        if unit == "player" then
            RecordPlayerChannelStop()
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
ns.FlushPendingAnnouncements = FlushPendingAnnouncements
ns.AppendSpellTooltipRecord = AppendSpellTooltipRecord

-- Blizzard Addon Compartment callbacks
function Scoopify_OnAddonCompartmentClick(_, button)
    ns:EnsureDB()
    if button == "RightButton" then
        if ns.Options and ns.Options.Open then ns.Options:Open() end
    else
        ScoopifyDB.showUI = not ScoopifyDB.showUI
        ns:NotifyVisuals()
    end
end

function Scoopify_OnAddonCompartmentEnter(_, menuButton)
    if not GameTooltip or not ScoopifyDB then return end
    local charData = ns:GetCharData()
    GameTooltip:SetOwner(menuButton or UIParent, "ANCHOR_LEFT")
    GameTooltip:SetText(L.ADDON_TITLE, 1, 0.82, 0)
    GameTooltip:AddDoubleLine(L.TT_CURRENT .. ":", ns:FormatNumber(charData.currentScoops), 0.85, 0.85, 0.85, 1, 1, 1)
    GameTooltip:AddDoubleLine(L.TT_ACCOUNT_TOTAL .. ":", ns:FormatNumber(ScoopifyDB.totalScoops), 0.85, 0.85, 0.85, 1, 0.82, 0)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L.COMPARTMENT_HINT, 0.65, 0.65, 0.65)
    GameTooltip:Show()
end

function Scoopify_OnAddonCompartmentLeave()
    if GameTooltip then GameTooltip:Hide() end
end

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
        local arg = rest:lower()
        if arg == "record" or arg == "banner" then
            if ns.UI and ns.UI.ShowRecordBanner then
                ns.UI:ShowRecordBanner("damage", "Pyroblast", 4210, "Ragnaros")
            end
            ns.Sounds:PlayForCrit(true, true, "damage")
        else
            ns:TestCrit(arg == "heal" and "heal" or "damage")
        end
    elseif cmd == "throttle" then
        local v = tonumber(rest)
        if v and v >= 0 and v <= 10 then
            ScoopifyDB.soundThrottle = v
            ns:Print(L.OPT_THROTTLE .. ": " .. tostring(v) .. "s")
            ns:NotifyVisuals()
        else
            ns:Print(L.OPT_THROTTLE .. ": " .. tostring(ScoopifyDB.soundThrottle or 0.1) .. "s (0-10)")
        end
    elseif cmd == "chance" then
        local v = tonumber(rest)
        if v and v >= 1 and v <= 100 then
            ScoopifyDB.soundChance = math.floor(v)
            ns:Print(L.OPT_CHANCE .. ": " .. tostring(ScoopifyDB.soundChance) .. "%")
            ns:NotifyVisuals()
        else
            ns:Print(L.OPT_CHANCE .. ": " .. tostring(ScoopifyDB.soundChance or 100) .. "% (1-100)")
        end
    elseif cmd == "filter" then
        local sub, val = rest:match("^(%S+)%s*(.-)$")
        sub = sub and sub:lower() or ""
        if sub == "off" or sub == "blacklist" or sub == "whitelist" then
            ScoopifyDB.spellFilterMode = sub
            ns:Print(string.format(L.FILTER_UPDATED, sub))
        elseif sub == "add" and val ~= "" then
            ScoopifyDB.spellFilterList = ScoopifyDB.spellFilterList or {}
            local id = tonumber(val)
            ScoopifyDB.spellFilterList[id or val:lower()] = true
            ns:Print(string.format(L.FILTER_UPDATED, "+" .. val))
        elseif sub == "remove" and val ~= "" then
            if ScoopifyDB.spellFilterList then
                local id = tonumber(val)
                ScoopifyDB.spellFilterList[id or val:lower()] = nil
            end
            ns:Print(string.format(L.FILTER_UPDATED, "-" .. val))
        elseif sub == "clear" then
            ScoopifyDB.spellFilterList = {}
            ns:Print(string.format(L.FILTER_UPDATED, "clear"))
        else
            ns:Print("Usage: /scoop filter off|blacklist|whitelist|add <id/name>|remove <id/name>|clear")
        end
        ns:NotifyVisuals()
    elseif cmd == "ignoretarget" then
        if rest == "" then
            ns:Print("Usage: /scoop ignoretarget <name|clear>")
        elseif rest:lower() == "clear" then
            ScoopifyDB.targetBlacklist = {}
            ns:Print(string.format(L.FILTER_UPDATED, "clear"))
        else
            ScoopifyDB.targetBlacklist = ScoopifyDB.targetBlacklist or {}
            local key = rest:lower()
            if ScoopifyDB.targetBlacklist[key] then
                ScoopifyDB.targetBlacklist[key] = nil
                ns:Print(string.format(L.TARGET_UNIGNORED, rest))
            else
                ScoopifyDB.targetBlacklist[key] = true
                ns:Print(string.format(L.TARGET_IGNORED, rest))
            end
        end
    elseif cmd == "records" then
        local charData = ns:GetCharData()
        local sub, spellArg = rest:match("^(%S+)%s*(.-)$")
        if sub and sub:lower() == "clear" and spellArg ~= "" and charData.spellRecords then
            charData.spellRecords[spellArg] = nil
            ns:Print(string.format(L.RECORD_CLEARED, spellArg))
        else
            local list = {}
            for sname, rec in pairs(charData.spellRecords or {}) do
                if type(rec) == "table" and (rec.crit or 0) > 0 then
                    list[#list + 1] = { name = sname, crit = rec.crit, target = rec.critTarget }
                end
            end
            table.sort(list, function(a, b) return a.crit > b.crit end)
            if #list == 0 then
                ns:Print(L.RECORDS_EMPTY)
            else
                ns:Print(L.RECORDS_HEADER)
                for i = 1, math.min(#list, 10) do
                    local r = list[i]
                    local tgt = r.target and (" (" .. r.target .. ")") or ""
                    print(string.format("  %d. %s: %s%s", i, r.name, ns:FormatNumber(r.crit), tgt))
                end
            end
        end
    elseif cmd == "mode" then
        local modeArg = rest:lower()
        if modeArg == "single" then
            ScoopifyDB.soundMode = "single"
        elseif modeArg == "random" then
            ScoopifyDB.soundMode = "random"
        elseif modeArg == "char" or modeArg == "per_char" then
            ScoopifyDB.soundMode = "per_char"
        else
            ns:Print(L.USAGE_MODE)
            return
        end
        ns:Print(L.TT_SOUND_MODE .. ": " .. ns.Sounds:GetModeLabel(ScoopifyDB.soundMode))
        ns:NotifyVisuals()
    elseif cmd == "theme" or cmd == "scheme" then
        local arg = rest:lower()
        if arg == "" then
            local cur = ns:GetColorScheme()
            if cur == "classic" then
                ScoopifyDB.colorScheme = "velvet_rose"
            elseif cur == "velvet_rose" then
                ScoopifyDB.colorScheme = "vivid_rose"
            else
                ScoopifyDB.colorScheme = "classic"
            end
        elseif arg == "classic" or arg == "default" then
            ScoopifyDB.colorScheme = "classic"
        elseif arg == "velvet" or arg == "velvet_rose" or arg == "velvetrose" or arg == "rose" then
            ScoopifyDB.colorScheme = "velvet_rose"
        elseif arg == "vivid" or arg == "vivid_rose" or arg == "vividrose" then
            ScoopifyDB.colorScheme = "vivid_rose"
        else
            ns:Print(L.USAGE_THEME)
            return
        end
        ns:Print(string.format(L.SCHEME_CHANGED_MSG, ns:GetColorSchemeLabel()))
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
    elseif cmd == "debug" then
        debugMode = not debugMode
        ns:Print(debugMode and L.DEBUG_ON_MSG or L.DEBUG_OFF_MSG)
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
            ns:Print(L.USAGE_RESET)
        end
    else
        ns:Print(L.HELP_HEADER)
        for _, line in ipairs(L.HELP_LINES) do
            print(line)
        end
    end
end
