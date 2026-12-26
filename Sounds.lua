local addonName, ns = ...
local L = ns.L

local Sounds = {}
ns.Sounds = Sounds

local BASE_PATH = "Interface\\AddOns\\" .. addonName .. "\\"
local SOUNDS_DIR = BASE_PATH .. "sounds\\"

local BUILTIN_SOUNDS = {
    {
        id = "scoops_classic",
        name = L.SND_SCOOPS_CLASSIC,
        kind = "file",
        path = SOUNDS_DIR .. "crit.mp3",
    },
    {
        id = "wow_coin",
        name = L.SND_WOW_COIN,
        kind = "kit",
        kit = (SOUNDKIT and SOUNDKIT.LOOT_WINDOW_COIN_SOUND) or 120,
    },
    {
        id = "wow_ready",
        name = L.SND_WOW_READY,
        kind = "kit",
        kit = (SOUNDKIT and SOUNDKIT.READY_CHECK) or 8960,
    },
    {
        id = "wow_raidwarn",
        name = L.SND_WOW_RAIDWARN,
        kind = "kit",
        kit = (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959,
    },
    {
        id = "wow_quest",
        name = L.SND_WOW_QUEST,
        kind = "kit",
        kit = (SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_COMPLETE) or 878,
    },
    {
        id = "wow_epicloot",
        name = L.SND_WOW_EPICLOOT,
        kind = "kit",
        kit = (SOUNDKIT and SOUNDKIT.UI_EPICLOOT_TOAST) or 31578,
    },
    {
        id = "wow_ping",
        name = L.SND_WOW_PING,
        kind = "kit",
        kit = (SOUNDKIT and SOUNDKIT.MAP_PING) or 3175,
    },
    {
        id = "wow_alarm",
        name = L.SND_WOW_ALARM,
        kind = "kit",
        kit = (SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 12889,
    },
    {
        id = "wow_pvp",
        name = L.SND_WOW_PVP,
        kind = "kit",
        kit = (SOUNDKIT and SOUNDKIT.PVP_THROUGH_QUEUE) or 8459,
    },
}

Sounds.lastRandomId = nil

local function CustomEntry(custom)
    return {
        id = custom.id,
        name = custom.name,
        kind = custom.kind or "file",
        path = custom.path,
        kit = custom.kit,
        isCustom = true,
    }
end

local function LSMEntry(lsm, lsmName)
    local path = lsm:Fetch("sound", lsmName, true)
    if type(path) ~= "string" or path == "" then return nil end
    return { id = "lsm:" .. lsmName, name = "[LSM] " .. lsmName, kind = "file", path = path, isLSM = true }
end

local function GetLSM()
    if LibStub then
        local ok, lsm = pcall(LibStub, "LibSharedMedia-3.0", true)
        if ok and lsm then
            return lsm
        end
    end
    return nil
end

function Sounds:NormalizeInput(rawInput)
    if type(rawInput) ~= "string" then return nil end
    local trimmed = rawInput:match("^%s*(.-)%s*$")
    if not trimmed or trimmed == "" then return nil end

    -- Numeric SoundKit ID
    if trimmed:match("^%d+$") then
        local kitId = tonumber(trimmed)
        if kitId and kitId > 0 then
            return { kind = "kit", kit = kitId, defaultName = "SoundKit #" .. kitId }
        end
    end

    -- Normalize slashes
    local normalized = trimmed:gsub("/", "\\")
    local path
    if normalized:lower():find("^interface\\") or normalized:lower():find("^sound\\") then
        path = normalized
    elseif normalized:find("\\") then
        path = BASE_PATH .. normalized
    else
        path = SOUNDS_DIR .. normalized
    end

    local baseName = path:match("([^\\]+)$") or normalized
    local cleanName = baseName:gsub("%.[^%.]+$", "")
    return { kind = "file", path = path, defaultName = cleanName ~= "" and cleanName or baseName }
end

-- withoutLSM: the random pool cannot hold LibSharedMedia sounds, so a crit need not fetch hundreds of them.
function Sounds:GetAll(withoutLSM)
    local list = {}
    local byId = {}

    for _, entry in ipairs(BUILTIN_SOUNDS) do
        list[#list + 1] = entry
        byId[entry.id] = entry
    end

    if ScoopifyDB and type(ScoopifyDB.customSounds) == "table" then
        for _, custom in ipairs(ScoopifyDB.customSounds) do
            if custom.id and custom.name and not byId[custom.id] then
                local entry = CustomEntry(custom)
                list[#list + 1] = entry
                byId[entry.id] = entry
            end
        end
    end

    local lsm = not withoutLSM and GetLSM()
    if lsm and lsm.List and lsm.Fetch then
        local names = lsm:List("sound")
        if type(names) == "table" then
            for _, lsmName in ipairs(names) do
                local entry = LSMEntry(lsm, lsmName)
                if entry and not byId[entry.id] then
                    list[#list + 1] = entry
                    byId[entry.id] = entry
                end
            end
        end
    end

    return list, byId
end

function Sounds:GetById(id)
    if not id or id == "none" then return nil end
    for _, entry in ipairs(BUILTIN_SOUNDS) do
        if entry.id == id then return entry end
    end
    if ScoopifyDB and type(ScoopifyDB.customSounds) == "table" then
        for _, custom in ipairs(ScoopifyDB.customSounds) do
            if custom.id == id and custom.name then return CustomEntry(custom) end
        end
    end
    local lsmName = type(id) == "string" and id:match("^lsm:(.+)$")
    local lsm = lsmName and GetLSM()
    if lsm and lsm.Fetch then
        return LSMEntry(lsm, lsmName)
    end
    return nil
end

function Sounds:GetDisplayName(id)
    if not id or id == "none" then return L.SOUND_NONE end
    local entry = self:GetById(id)
    if entry then return entry.name end
    return id
end

function Sounds:AddCustom(rawInput, customName)
    local parsed = self:NormalizeInput(rawInput)
    if not parsed then return nil, L.CUSTOM_INVALID end

    ScoopifyDB.customSounds = ScoopifyDB.customSounds or {}
    local name = (type(customName) == "string" and customName:match("^%s*(.-)%s*$")) or ""
    if name == "" then
        name = parsed.defaultName
    end

    local slug = name:lower():gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", "")
    if slug == "" then slug = "sound" end
    local id = "custom_" .. slug
    local suffix = 1
    while self:GetById(id) do
        suffix = suffix + 1
        id = "custom_" .. slug .. "_" .. suffix
    end

    local entry = {
        id = id,
        name = name,
        kind = parsed.kind,
        path = parsed.path,
        kit = parsed.kit,
    }
    table.insert(ScoopifyDB.customSounds, entry)

    ScoopifyDB.soundPool = ScoopifyDB.soundPool or {}
    ScoopifyDB.soundPool[id] = true

    return entry
end

function Sounds:RemoveCustom(id)
    if not ScoopifyDB or type(ScoopifyDB.customSounds) ~= "table" then return nil end
    for i, entry in ipairs(ScoopifyDB.customSounds) do
        if entry.id == id then
            table.remove(ScoopifyDB.customSounds, i)
            if ScoopifyDB.soundPool then
                ScoopifyDB.soundPool[id] = nil
            end
            if ScoopifyDB.soundId == id then
                ScoopifyDB.soundId = "scoops_classic"
            end
            if ScoopifyDB.healSoundId == id then
                ScoopifyDB.healSoundId = "none"
            end
            if ScoopifyDB.characters then
                for _, charData in pairs(ScoopifyDB.characters) do
                    if charData.soundId == id then
                        charData.soundId = nil
                    end
                end
            end
            return entry
        end
    end
    return nil
end

function Sounds:GetEnabledPool()
    local list = self:GetAll(true)
    local pool = {}
    local enabledMap = (ScoopifyDB and ScoopifyDB.soundPool) or {}
    for _, entry in ipairs(list) do
        if enabledMap[entry.id] then
            pool[#pool + 1] = entry
        end
    end
    return pool
end

function Sounds:PickRandomSound()
    local pool = self:GetEnabledPool()
    if #pool == 0 then
        return self:GetById(ScoopifyDB and ScoopifyDB.soundId) or BUILTIN_SOUNDS[1]
    end
    if #pool == 1 then
        self.lastRandomId = pool[1].id
        return pool[1]
    end

    -- Avoid playing the exact same sound twice in a row when pool has 2+ entries
    local candidates = {}
    for _, entry in ipairs(pool) do
        if entry.id ~= self.lastRandomId then
            candidates[#candidates + 1] = entry
        end
    end
    local pick = candidates[math.random(#candidates)] or pool[math.random(#pool)]
    self.lastRandomId = pick.id
    return pick
end

function Sounds:ResolveCritSound(kind)
    if not ScoopifyDB then return BUILTIN_SOUNDS[1] end

    if kind == "heal" and ScoopifyDB.healSoundId and ScoopifyDB.healSoundId ~= "none" then
        local healEntry = self:GetById(ScoopifyDB.healSoundId)
        if healEntry then
            return healEntry
        end
    end

    local mode = ScoopifyDB.soundMode or "single"
    if mode == "random" then
        return self:PickRandomSound()
    elseif mode == "per_char" then
        local charData = ns.GetCharData and ns:GetCharData()
        if charData and charData.soundId then
            local charEntry = self:GetById(charData.soundId)
            if charEntry then
                return charEntry
            end
        end
    end

    return self:GetById(ScoopifyDB.soundId) or BUILTIN_SOUNDS[1]
end

function Sounds:PlayEntry(entry, reportError)
    if not entry then return false end
    local channel = (ScoopifyDB and ScoopifyDB.channel) or "Master"

    local played = false
    if entry.kind == "kit" and entry.kit then
        if PlaySound then
            local ok, willPlay = pcall(PlaySound, entry.kit, channel)
            played = ok and willPlay and true or false
        end
    elseif entry.path then
        if PlaySoundFile then
            local ok, willPlay = pcall(PlaySoundFile, entry.path, channel)
            -- The client answers nil, not false, when it cannot play.
            played = ok and willPlay and true or false
        end
    end

    if not played and reportError and ns.Print then
        ns:Print(string.format(L.SOUND_PLAY_FAILED, entry.name or entry.id or "?"))
    end
    return played
end

function Sounds:PlayById(id, reportError)
    local entry = self:GetById(id)
    if not entry then return false end
    return self:PlayEntry(entry, reportError)
end

function Sounds:PlayForCrit(reportError, kind)
    local entry = self:ResolveCritSound(kind)
    return self:PlayEntry(entry, reportError == true), entry
end

function Sounds:GetModeLabel(mode)
    if mode == "random" then return L.SOUND_MODE_RANDOM end
    if mode == "per_char" then return L.SOUND_MODE_PER_CHAR end
    return L.SOUND_MODE_SINGLE
end
