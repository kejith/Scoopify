local _, ns = ...
local L = ns.L

local UI = {}
ns.UI = UI

local BORDER_NORMAL = { 0.45, 0.45, 0.5, 0.85 }
local BORDER_DRAG = { 1, 0.82, 0, 1 }
local BORDER_RECORD = { 1, 0.82, 0, 1 }

local frame = CreateFrame("Frame", "ScoopifyCounterFrame", UIParent, "BackdropTemplate")
frame:SetSize(164, 46)
frame:SetPoint("CENTER", 0, 150)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetClampedToScreen(true)

frame:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
})
frame:SetBackdropColor(0.06, 0.07, 0.1, 0.84)
frame:SetBackdropBorderColor(unpack(BORDER_NORMAL))

local primaryText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
primaryText:SetPoint("TOP", frame, "TOP", 0, -6)
local fontFile = primaryText:GetFont()
if fontFile then
    primaryText:SetFont(fontFile, 14, "OUTLINE")
end
primaryText:SetTextColor(1, 0.82, 0)

local secondaryText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
secondaryText:SetPoint("TOP", primaryText, "BOTTOM", 0, -2)
if fontFile then
    secondaryText:SetFont(fontFile, 11, "OUTLINE")
end
secondaryText:SetTextColor(0.75, 0.85, 0.95)

local flashToken = 0

local function GetClassColorHex(classFile)
    if classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile] then
        local c = RAID_CLASS_COLORS[classFile]
        return ns:RGBToHex(c.r, c.g, c.b)
    end
    return "|cffffffff"
end

function UI:ApplyPosition()
    if not ScoopifyDB then return end
    if type(ScoopifyDB.uiPoint) == "string" then
        frame:ClearAllPoints()
        frame:SetPoint(
            ScoopifyDB.uiPoint,
            UIParent,
            ScoopifyDB.uiRelativePoint or "CENTER",
            ScoopifyDB.uiX or 0,
            ScoopifyDB.uiY or 150
        )
    end
end

function UI:Update()
    if not ScoopifyDB or not ScoopifyDB.showUI then
        frame:Hide()
        return
    end
    frame:Show()

    local charData = ns:GetCharData()
    local currentStr = ns:FormatNumber(charData.currentScoops)
    local charStr = ns:FormatNumber(charData.scoops)
    local totalStr = ns:FormatNumber(ScoopifyDB.totalScoops)
    local mode = ScoopifyDB.displayMode or "all"

    if mode == "current" then
        primaryText:ClearAllPoints()
        primaryText:SetPoint("CENTER", frame, "CENTER", 0, 0)
        primaryText:SetText(string.format(L.HUD_SCOOPS_SINGLE, currentStr))
        secondaryText:Hide()
        frame:SetHeight(34)
    elseif mode == "char" then
        primaryText:ClearAllPoints()
        primaryText:SetPoint("CENTER", frame, "CENTER", 0, 0)
        primaryText:SetText(string.format(L.HUD_SCOOPS_SINGLE, charStr))
        secondaryText:Hide()
        frame:SetHeight(34)
    elseif mode == "total" then
        primaryText:ClearAllPoints()
        primaryText:SetPoint("CENTER", frame, "CENTER", 0, 0)
        primaryText:SetText(string.format(L.HUD_SCOOPS_SINGLE, totalStr))
        secondaryText:Hide()
        frame:SetHeight(34)
    elseif mode == "both" then
        primaryText:ClearAllPoints()
        primaryText:SetPoint("TOP", frame, "TOP", 0, -7)
        primaryText:SetText(L.HUD_CHAR_LABEL .. ": " .. charStr)
        secondaryText:SetText(L.HUD_TOTAL_LABEL .. ": " .. totalStr)
        secondaryText:Show()
        frame:SetHeight(46)
    else
        primaryText:ClearAllPoints()
        primaryText:SetPoint("TOP", frame, "TOP", 0, -7)
        primaryText:SetText(L.HUD_CURRENT_LABEL .. ": " .. currentStr)
        secondaryText:SetText(L.HUD_CHAR_LABEL .. ": " .. charStr .. "  |  " .. L.HUD_TOTAL_LABEL .. ": " .. totalStr)
        secondaryText:Show()
        frame:SetHeight(46)
    end

    local w1 = primaryText:GetStringWidth() or 100
    local w2 = secondaryText:IsShown() and (secondaryText:GetStringWidth() or 0) or 0
    frame:SetWidth(math.max(132, math.floor(math.max(w1, w2) + 28)))

    if ScoopifyDB.active then
        frame:SetAlpha(1)
    else
        frame:SetAlpha(0.55)
    end
end

function UI:Flash(isRecord)
    if not frame:IsShown() then return end
    flashToken = flashToken + 1
    local myToken = flashToken

    if isRecord then
        frame:SetBackdropBorderColor(unpack(BORDER_RECORD))
        frame:SetBackdropColor(0.22, 0.16, 0.03, 0.92)
    else
        local r, g, b = ns:HexToRGB(ScoopifyDB and ScoopifyDB.color)
        frame:SetBackdropBorderColor(r, g, b, 1)
        frame:SetBackdropColor(r * 0.18, g * 0.18, b * 0.18, 0.9)
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(isRecord and 0.65 or 0.25, function()
            if myToken ~= flashToken then return end
            frame:SetBackdropBorderColor(unpack(BORDER_NORMAL))
            frame:SetBackdropColor(0.06, 0.07, 0.1, 0.84)
        end)
    end
end

frame:SetScript("OnDragStart", function(self)
    if not ScoopifyDB or not ScoopifyDB.showUI or ScoopifyDB.lockUI then return end
    self:StartMoving()
    self:SetBackdropBorderColor(unpack(BORDER_DRAG))
end)

frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    self:SetBackdropBorderColor(unpack(BORDER_NORMAL))
    if ScoopifyDB then
        local point, _, relativePoint, xOfs, yOfs = self:GetPoint()
        ScoopifyDB.uiPoint = point
        ScoopifyDB.uiRelativePoint = relativePoint
        ScoopifyDB.uiX = xOfs
        ScoopifyDB.uiY = yOfs
    end
end)

frame:SetScript("OnMouseUp", function(_, button)
    if button ~= "RightButton" then return end
    if IsControlKeyDown and IsControlKeyDown() then
        ns:ResetCurrent()
    elseif IsShiftKeyDown and IsShiftKeyDown() then
        if ScoopifyDB then
            ScoopifyDB.lockUI = not ScoopifyDB.lockUI
            ns:Print(ScoopifyDB.lockUI and L.HUD_LOCKED_MSG or L.HUD_UNLOCKED_MSG)
            ns:NotifyVisuals()
        end
    elseif ns.Options and ns.Options.Open then
        ns.Options:Open()
    end
end)

frame:SetScript("OnEnter", function(self)
    if not GameTooltip or not ScoopifyDB then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:ClearLines()

    local charData, currentKey = ns:GetCharData()
    local r, g, b = ns:HexToRGB(ScoopifyDB.color)
    GameTooltip:AddLine(L.TT_HEADER, r, g, b)
    GameTooltip:AddLine(" ")

    GameTooltip:AddDoubleLine(L.TT_CURRENT .. ":", ns:FormatNumber(charData.currentScoops), 1, 1, 1, 0.3, 1, 0.5)
    GameTooltip:AddDoubleLine(L.TT_SESSION .. ":", ns:FormatNumber(ns.sessionScoops), 0.8, 0.8, 0.8, 1, 1, 1)
    GameTooltip:AddLine(" ")

    GameTooltip:AddDoubleLine(L.TT_THIS_CHAR .. " (" .. charData.name .. "):", ns:FormatNumber(charData.scoops), 1, 1, 1, 1, 0.82, 0)
    GameTooltip:AddDoubleLine(L.TT_CHAR_RECORD .. ":", ns:FormatNumber(charData.record), 0.8, 0.8, 0.8, 1, 1, 1)

    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(L.TT_ACCOUNT_TOTAL .. ":", ns:FormatNumber(ScoopifyDB.totalScoops), 1, 1, 1, 0.2, 0.85, 1)
    local globalRecStr = ns:FormatNumber(ScoopifyDB.recordPlayer)
    if ScoopifyDB.recordChar and ScoopifyDB.recordChar ~= "" then
        globalRecStr = globalRecStr .. " (" .. ScoopifyDB.recordChar .. ")"
    end
    GameTooltip:AddDoubleLine(L.TT_ACCOUNT_RECORD .. ":", globalRecStr, 0.8, 0.8, 0.8, 1, 0.82, 0)

    local chars = ns:GetSortedCharacters()
    if #chars > 1 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L.TT_TOP_CHARS, 1, 0.82, 0)
        local maxShow = math.min(#chars, 8)
        for i = 1, maxShow do
            local c = chars[i]
            local prefix = (c.key == currentKey) and "> " or "  "
            local coloredName = prefix .. GetClassColorHex(c.classFile) .. c.name .. "|r"
            GameTooltip:AddDoubleLine(coloredName, ns:FormatNumber(c.scoops), 1, 1, 1, 0.9, 0.9, 0.9)
        end
    end

    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(L.TT_SOUND_MODE .. ":", ns.Sounds:GetModeLabel(ScoopifyDB.soundMode), 0.75, 0.75, 0.75, 1, 1, 1)
    if ScoopifyDB.soundMode == "random" then
        local pool = ns.Sounds:GetEnabledPool()
        GameTooltip:AddDoubleLine(L.TT_ACTIVE_SOUND .. ":", tostring(#pool) .. " Sounds", 0.75, 0.75, 0.75, 1, 1, 1)
    else
        local activeId = (ScoopifyDB.soundMode == "per_char" and charData.soundId) or ScoopifyDB.soundId
        GameTooltip:AddDoubleLine(L.TT_ACTIVE_SOUND .. ":", ns.Sounds:GetDisplayName(activeId), 0.75, 0.75, 0.75, 1, 1, 1)
    end
    GameTooltip:AddDoubleLine(L.TT_DETECTION .. ":", ns:GetDetectionLabel(), 0.75, 0.75, 0.75, 0.8, 0.9, 0.8)

    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(ScoopifyDB.lockUI and L.TT_HINT_LOCKED or L.TT_HINT_MOVE, 0.6, 0.6, 0.6)
    GameTooltip:AddLine(L.TT_HINT_MENU, 0.6, 0.6, 0.6)
    GameTooltip:AddLine(L.TT_HINT_RESET_CURRENT, 0.6, 0.6, 0.6)
    GameTooltip:AddLine(L.TT_HINT_LOCK, 0.6, 0.6, 0.6)

    GameTooltip:Show()
end)

frame:SetScript("OnLeave", function()
    if GameTooltip then
        GameTooltip:Hide()
    end
end)

UI.frame = frame
