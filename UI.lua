local addonName, ns = ...
local L = ns.L

local UI = {}
ns.UI = UI

local ICON_PATH = "Interface\\AddOns\\" .. addonName .. "\\Media\\Icon"
local HEADER_HEIGHT = 28
local DEFAULT_WIDTH = 224

local function HasAtlas(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

local function ApplyAtlasOrColor(tex, atlasName, r, g, b, a)
    if tex.SetAtlas and HasAtlas(atlasName) then
        tex:SetAtlas(atlasName, false)
        return true
    end
    tex:SetColorTexture(r or 0.08, g or 0.07, b or 0.06, a or 0.85)
    return false
end

local frame = CreateFrame("Frame", "ScoopifyCounterFrame", UIParent, "BackdropTemplate")
frame:SetSize(DEFAULT_WIDTH, 76)
frame:SetPoint("CENTER", 0, 150)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetClampedToScreen(true)

-- Native WoW Forever DamageMeter-style header bar
local headerBg = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
headerBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
headerBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
headerBg:SetHeight(HEADER_HEIGHT)
local usingNativeHeader = ApplyAtlasOrColor(headerBg, "ui-damagemeters-header-bar", 0.09, 0.07, 0.05, 0.92)

if not usingNativeHeader then
    local headerLine = frame:CreateTexture(nil, "BORDER")
    headerLine:SetPoint("TOPLEFT", headerBg, "BOTTOMLEFT", 0, 1)
    headerLine:SetPoint("TOPRIGHT", headerBg, "BOTTOMRIGHT", 0, 1)
    headerLine:SetHeight(1)
    headerLine:SetColorTexture(0.78, 0.61, 0.2, 0.75)
end

-- Header icon & title
local headerIcon = frame:CreateTexture(nil, "OVERLAY")
headerIcon:SetSize(16, 16)
headerIcon:SetPoint("LEFT", headerBg, "LEFT", 6, 1)
headerIcon:SetTexture(ICON_PATH)
headerIcon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

local headerTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalMed1")
headerTitle:SetPoint("LEFT", headerIcon, "RIGHT", 5, 0)
headerTitle:SetJustifyH("LEFT")
headerTitle:SetText(L.ADDON_TITLE)
headerTitle:SetTextColor(1, 0.82, 0)

-- Helper for compact header button tooltip
local function AttachButtonTooltip(btn, text)
    btn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(text, 1, 0.82, 0, 1, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

-- Button 1 (rightmost): Collapse / Expand (exact WoW Forever DamageMeter button)
local minimizeBtn = CreateFrame("Button", nil, frame)
minimizeBtn:SetSize(18, 19)
minimizeBtn:SetPoint("RIGHT", headerBg, "RIGHT", -4, 1)
minimizeBtn:SetFrameLevel(frame:GetFrameLevel() + 3)

local function UpdateMinimizeButtonArt(isMinimized)
    local normalAtlas = isMinimized and "ui-questtrackerbutton-expand-all" or "ui-questtrackerbutton-collapse-all"
    local pushedAtlas = isMinimized and "ui-questtrackerbutton-expand-all-pressed" or "ui-questtrackerbutton-collapse-all-pressed"
    if minimizeBtn.SetNormalAtlas and HasAtlas(normalAtlas) then
        minimizeBtn:SetNormalAtlas(normalAtlas)
        minimizeBtn:SetPushedAtlas(pushedAtlas)
        if HasAtlas("ui-questtrackerbutton-red-highlight") then
            minimizeBtn:SetHighlightAtlas("ui-questtrackerbutton-red-highlight", "ADD")
        end
    else
        minimizeBtn:SetNormalTexture(isMinimized and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
        minimizeBtn:SetPushedTexture(isMinimized and "Interface\\Buttons\\UI-PlusButton-Down" or "Interface\\Buttons\\UI-MinusButton-Down")
        minimizeBtn:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
    end
end
UpdateMinimizeButtonArt(false)
AttachButtonTooltip(minimizeBtn, L.BTN_TT_MINIMIZE)
minimizeBtn:SetScript("OnClick", function()
    if not ScoopifyDB then return end
    ScoopifyDB.minimized = not ScoopifyDB.minimized
    UI:Update()
end)

-- Button 2: Settings gear (exact WoW Forever DamageMeter gear button)
local settingsBtn = CreateFrame("Button", nil, frame)
settingsBtn:SetSize(20, 20)
settingsBtn:SetPoint("RIGHT", minimizeBtn, "LEFT", -2, 0)
settingsBtn:SetFrameLevel(frame:GetFrameLevel() + 3)
if settingsBtn.SetNormalAtlas and HasAtlas("common-dropdown-a-button-settings-shadowless") then
    settingsBtn:SetNormalAtlas("common-dropdown-a-button-settings-shadowless")
    if HasAtlas("common-dropdown-a-button-settings-pressed-shadowless") then
        settingsBtn:SetPushedAtlas("common-dropdown-a-button-settings-pressed-shadowless")
    end
    if HasAtlas("common-dropdown-a-button-settings-hover-shadowless") then
        settingsBtn:SetHighlightAtlas("common-dropdown-a-button-settings-hover-shadowless")
    end
else
    settingsBtn:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
    settingsBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
end
AttachButtonTooltip(settingsBtn, L.BTN_TT_SETTINGS)
settingsBtn:SetScript("OnClick", function()
    if ns.Options and ns.Options.Open then
        ns.Options:Open()
    end
end)

-- Button 3: Reset Current counter (styled in matching dark beveled button frame)
local resetBtn = CreateFrame("Button", nil, frame)
resetBtn:SetSize(20, 20)
resetBtn:SetPoint("RIGHT", settingsBtn, "LEFT", -2, 0)
resetBtn:SetFrameLevel(frame:GetFrameLevel() + 3)
if resetBtn.SetNormalAtlas and HasAtlas("common-dropdown-a-button-shadowless") then
    resetBtn:SetNormalAtlas("common-dropdown-a-button-shadowless")
    if HasAtlas("common-dropdown-a-button-pressed") then
        resetBtn:SetPushedAtlas("common-dropdown-a-button-pressed")
    end
    if HasAtlas("common-dropdown-a-button-hover") then
        resetBtn:SetHighlightAtlas("common-dropdown-a-button-hover")
    end
    local icon = resetBtn:CreateTexture(nil, "OVERLAY")
    icon:SetSize(12, 12)
    icon:SetPoint("CENTER", 0, 0)
    if icon.SetAtlas and HasAtlas("uitools-icon-refresh") then
        icon:SetAtlas("uitools-icon-refresh", false)
        icon:SetVertexColor(1, 0.82, 0, 0.95)
    else
        icon:SetTexture("Interface\\TimeManager\\ResetButton")
    end
else
    resetBtn:SetNormalTexture("Interface\\TimeManager\\ResetButton")
    resetBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
end
AttachButtonTooltip(resetBtn, L.BTN_TT_RESET)
resetBtn:SetScript("OnClick", function()
    ns:ResetCurrent()
end)

-- Anchor title right edge cleanly before the buttons
headerTitle:SetPoint("RIGHT", resetBtn, "LEFT", -4, 0)

-- Body container (hidden when minimized)
local body = CreateFrame("Frame", nil, frame)
body:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -(HEADER_HEIGHT - 2))
body:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)

local bodyBg = body:CreateTexture(nil, "BACKGROUND", nil, 0)
bodyBg:SetAllPoints(body)
local usingNativeBody = ApplyAtlasOrColor(bodyBg, "damagemeters-background", 0.05, 0.05, 0.05, 0.72)
if usingNativeBody then
    bodyBg:SetAlpha(0.82)
end

-- Subtle primary row bar background (like a DamageMeter entry row)
local primaryRowBg = body:CreateTexture(nil, "BACKGROUND", nil, 1)
primaryRowBg:SetPoint("TOPLEFT", body, "TOPLEFT", 5, -5)
primaryRowBg:SetPoint("TOPRIGHT", body, "TOPRIGHT", -5, -5)
primaryRowBg:SetHeight(22)
if not ApplyAtlasOrColor(primaryRowBg, "ui-damagemeters-bar-shadowbg", 0.14, 0.11, 0.06, 0.55) then
    primaryRowBg:SetColorTexture(0.14, 0.11, 0.06, 0.55)
else
    primaryRowBg:SetAlpha(0.75)
end

-- Warm crit glow overlay (additive pulse on crits & gold glow on new records)
local flashGlow = body:CreateTexture(nil, "ARTWORK", nil, 2)
flashGlow:SetPoint("TOPLEFT", primaryRowBg, "TOPLEFT", 0, 0)
flashGlow:SetPoint("BOTTOMRIGHT", primaryRowBg, "BOTTOMRIGHT", 0, 0)
flashGlow:SetColorTexture(1, 0.82, 0, 0)
flashGlow:SetBlendMode("ADD")
flashGlow:Hide()

local dragBorder = frame:CreateTexture(nil, "OVERLAY")
dragBorder:SetPoint("TOPLEFT", headerBg, "TOPLEFT", 0, 0)
dragBorder:SetPoint("TOPRIGHT", headerBg, "TOPRIGHT", 0, 0)
dragBorder:SetHeight(2)
dragBorder:SetColorTexture(1, 0.82, 0, 0.9)
dragBorder:Hide()

local primaryLabel = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
primaryLabel:SetPoint("LEFT", primaryRowBg, "LEFT", 7, 0)
primaryLabel:SetJustifyH("LEFT")
primaryLabel:SetTextColor(0.95, 0.86, 0.62)

local primaryValue = body:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
primaryValue:SetPoint("RIGHT", primaryRowBg, "RIGHT", -7, 0)
primaryValue:SetJustifyH("RIGHT")
local valueFont = primaryValue:GetFont()
if valueFont then
    primaryValue:SetFont(valueFont, 15, "OUTLINE")
end
primaryValue:SetTextColor(1, 0.84, 0.12)

local secondaryLeft = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
secondaryLeft:SetPoint("TOPLEFT", primaryRowBg, "BOTTOMLEFT", 4, -5)
secondaryLeft:SetJustifyH("LEFT")
secondaryLeft:SetTextColor(0.84, 0.8, 0.72)

local secondaryRight = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
secondaryRight:SetPoint("TOPRIGHT", primaryRowBg, "BOTTOMRIGHT", -4, -5)
secondaryRight:SetJustifyH("RIGHT")
secondaryRight:SetTextColor(0.84, 0.8, 0.72)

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
    local isMinimized = ScoopifyDB.minimized and true or false

    UpdateMinimizeButtonArt(isMinimized)

    if isMinimized then
        body:Hide()
        local headerNum = (mode == "char" and charStr) or (mode == "total" and totalStr) or currentStr
        headerTitle:SetText(L.ADDON_TITLE .. " |cffffffff" .. headerNum .. "|r")
        frame:SetHeight(HEADER_HEIGHT)
        frame:SetWidth(DEFAULT_WIDTH)
    else
        body:Show()
        headerTitle:SetText(L.ADDON_TITLE)

        if mode == "current" then
            primaryLabel:SetText(L.HUD_CURRENT_LABEL)
            primaryValue:SetText(currentStr)
            secondaryLeft:Hide()
            secondaryRight:Hide()
            frame:SetHeight(HEADER_HEIGHT + 30)
        elseif mode == "char" then
            primaryLabel:SetText(L.HUD_CHAR_LABEL)
            primaryValue:SetText(charStr)
            secondaryLeft:Hide()
            secondaryRight:Hide()
            frame:SetHeight(HEADER_HEIGHT + 30)
        elseif mode == "total" then
            primaryLabel:SetText(L.HUD_TOTAL_LABEL)
            primaryValue:SetText(totalStr)
            secondaryLeft:Hide()
            secondaryRight:Hide()
            frame:SetHeight(HEADER_HEIGHT + 30)
        elseif mode == "both" then
            primaryLabel:SetText(L.HUD_CHAR_LABEL)
            primaryValue:SetText(charStr)
            secondaryLeft:SetText(L.HUD_TOTAL_LABEL .. ":")
            secondaryRight:SetText("|cffffd100" .. totalStr .. "|r")
            secondaryLeft:Show()
            secondaryRight:Show()
            frame:SetHeight(HEADER_HEIGHT + 48)
        else
            primaryLabel:SetText(L.HUD_CURRENT_LABEL)
            primaryValue:SetText(currentStr)
            secondaryLeft:SetText(L.HUD_CHAR_LABEL .. ": |cffffffff" .. charStr .. "|r")
            secondaryRight:SetText(L.HUD_TOTAL_LABEL .. ": |cffffd100" .. totalStr .. "|r")
            secondaryLeft:Show()
            secondaryRight:Show()
            frame:SetHeight(HEADER_HEIGHT + 48)
        end

        local row1W = (primaryLabel:GetStringWidth() or 60) + (primaryValue:GetStringWidth() or 30) + 38
        local row2W = secondaryLeft:IsShown()
            and ((secondaryLeft:GetStringWidth() or 0) + (secondaryRight:GetStringWidth() or 0) + 36)
            or 0
        frame:SetWidth(math.max(DEFAULT_WIDTH, math.floor(math.max(row1W, row2W))))
    end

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

    if body:IsShown() then
        if isRecord then
            flashGlow:SetColorTexture(1, 0.82, 0.1, 0.55)
            primaryValue:SetTextColor(1, 0.96, 0.55)
        else
            local r, g, b = ns:HexToRGB(ScoopifyDB and ScoopifyDB.color)
            flashGlow:SetColorTexture(r, g, b, 0.35)
            primaryValue:SetTextColor(1, 0.92, 0.45)
        end
        flashGlow:Show()
    else
        headerTitle:SetTextColor(1, 1, 0.65)
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(isRecord and 0.65 or 0.25, function()
            if myToken ~= flashToken then return end
            flashGlow:Hide()
            primaryValue:SetTextColor(1, 0.84, 0.12)
            headerTitle:SetTextColor(1, 0.82, 0)
        end)
    end
end

frame:SetScript("OnDragStart", function(self)
    if not ScoopifyDB or not ScoopifyDB.showUI or ScoopifyDB.lockUI then return end
    self:StartMoving()
    dragBorder:Show()
end)

frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    dragBorder:Hide()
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
UI.resetButton = resetBtn
UI.settingsButton = settingsBtn
UI.minimizeButton = minimizeBtn
